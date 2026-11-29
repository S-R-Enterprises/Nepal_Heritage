import { Prisma, type Message, type User } from '@prisma/client';
import { badRequest, conflict, forbidden, notFound } from '../../common/errors/AppError';
import { normalizeUsername } from '../../common/utils/username';
import { prisma } from '../../db/prisma';
import type { AddFriendInput, SendMessageInput } from './social.schemas';

/** Prisma BIGINT ids are converted here so no BigInt reaches JSON.stringify. */
function id(value: bigint): number {
  return Number(value);
}

function pair(a: bigint, b: bigint) {
  return a < b
    ? { userAId: a, userBId: b, userLowId: a, userHighId: b }
    : { userAId: b, userBId: a, userLowId: b, userHighId: a };
}

/** Deliberately small: a friend does not need another traveller's email/phone. */
export function socialUser(user: User) {
  return {
    id: id(user.id),
    name: user.name,
    displayName: user.nickname || user.name,
    nickname: user.nickname,
    username: user.username,
    countryCode: user.countryCode,
    totalXp: user.totalXp,
    levelNo: user.levelNo,
  };
}

export function mapMessage(message: Message) {
  return {
    id: id(message.id),
    conversationId: id(message.conversationId),
    senderId: id(message.senderId),
    body: message.body,
    kind: message.kind,
    payload: (message.payload ?? {}) as Record<string, unknown>,
    createdAt: message.createdAt,
  };
}

type RequestRow = Prisma.FriendRequestGetPayload<{
  include: { requester: true; recipient: true };
}>;

function requestView(row: RequestRow, viewerId: bigint) {
  const outgoing = row.requesterId === viewerId;
  return {
    id: id(row.id),
    direction: outgoing ? ('outgoing' as const) : ('incoming' as const),
    status: row.status,
    createdAt: row.createdAt,
    user: socialUser(outgoing ? row.recipient : row.requester),
  };
}

function requireHandleTarget(target: User, viewerId: bigint) {
  if (target.id === viewerId) {
    throw badRequest('CANNOT_ADD_SELF', 'You cannot add yourself as a friend.');
  }
  if (target.deletedAt) throw notFound('USER_NOT_FOUND', 'That traveller was not found.');
}

async function acceptRequestRow(row: RequestRow, userId: bigint) {
  if (row.status !== 'pending')
    throw notFound('REQUEST_NOT_FOUND', 'That request is no longer pending.');
  if (row.recipientId !== userId) {
    throw forbidden('NOT_REQUEST_RECIPIENT', 'Only the recipient can accept this request.');
  }

  const keys = pair(row.requesterId, row.recipientId);
  await prisma.$transaction([
    prisma.friendship.upsert({
      where: { friendship_pair_uq: { userAId: keys.userAId, userBId: keys.userBId } },
      create: { userAId: keys.userAId, userBId: keys.userBId },
      update: {},
    }),
    prisma.friendRequest.update({
      where: { id: row.id },
      data: { status: 'accepted' },
    }),
  ]);

  return { accepted: true, friend: socialUser(row.requester) };
}

export async function listFriends(userId: bigint) {
  const [friendships, requests] = await Promise.all([
    prisma.friendship.findMany({
      where: { OR: [{ userAId: userId }, { userBId: userId }] },
      include: { userA: true, userB: true },
      orderBy: { createdAt: 'desc' },
    }),
    prisma.friendRequest.findMany({
      where: {
        status: 'pending',
        OR: [{ requesterId: userId }, { recipientId: userId }],
      },
      include: { requester: true, recipient: true },
      orderBy: { createdAt: 'desc' },
    }),
  ]);

  return {
    friends: friendships.map((row) => socialUser(row.userAId === userId ? row.userB : row.userA)),
    requests: requests.map((row) => requestView(row, userId)),
  };
}

/**
 * Resolves a friend request target. A numeric id or an exact username is
 * unambiguous; the legacy free-form handle is only accepted when exactly one
 * user matches, so a request can never land on the wrong traveller.
 */
async function findFriendTarget(viewerId: bigint, input: AddFriendInput) {
  if (input.userId !== undefined) {
    const target = await prisma.user.findUnique({ where: { id: input.userId } });
    if (!target || target.deletedAt) {
      throw notFound('USER_NOT_FOUND', 'That traveller was not found.');
    }
    requireHandleTarget(target, viewerId);
    return target;
  }

  const username = normalizeUsername(input.username ?? input.handle ?? '');
  if (username) {
    const target = await prisma.user.findUnique({ where: { username } });
    if (target && !target.deletedAt) {
      requireHandleTarget(target, viewerId);
      return target;
    }
    if (target?.deletedAt) throw notFound('USER_NOT_FOUND', 'That traveller was not found.');
    if (input.username !== undefined) {
      throw notFound('USER_NOT_FOUND', 'No traveller uses that username.');
    }
  }

  const handle = input.handle?.trim();
  if (!handle) throw notFound('USER_NOT_FOUND', 'No traveller uses that handle.');
  const matches = await prisma.user.findMany({
    where: {
      deletedAt: null,
      OR: [
        { nickname: { equals: handle, mode: 'insensitive' } },
        { email: { equals: handle, mode: 'insensitive' } },
      ],
    },
    take: 2,
  });
  if (matches.length === 0) throw notFound('USER_NOT_FOUND', 'No traveller uses that handle.');
  if (matches.length > 1) {
    throw conflict(
      'AMBIGUOUS_HANDLE',
      'That matches more than one traveller. Search by username to choose one.',
    );
  }
  const [target] = matches;
  if (!target) throw notFound('USER_NOT_FOUND', 'No traveller uses that handle.');
  requireHandleTarget(target, viewerId);
  return target;
}

/**
 * Adds a friend by id or unique username. When the target already sent a
 * pending request, this call accepts it instead of creating a second row.
 */
export async function addFriend(userId: bigint, input: AddFriendInput) {
  const target = await findFriendTarget(userId, input);

  const keys = pair(userId, target.id);
  const friendship = await prisma.friendship.findUnique({
    where: { friendship_pair_uq: { userAId: keys.userAId, userBId: keys.userBId } },
  });
  if (friendship) return { accepted: true, friend: socialUser(target) };

  const existing = await prisma.friendRequest.findUnique({
    where: {
      friend_request_pair_uq: { userLowId: keys.userLowId, userHighId: keys.userHighId },
    },
    include: { requester: true, recipient: true },
  });

  if (existing?.status === 'pending') {
    if (existing.recipientId === userId && existing.requesterId === target.id) {
      return acceptRequestRow(existing, userId);
    }
    // Already pending in our direction: reuse it, never insert a duplicate.
    return { accepted: false, request: requestView(existing, userId) };
  }

  const data = {
    requesterId: userId,
    recipientId: target.id,
    ...keys,
    status: 'pending' as const,
  };
  const row = existing
    ? await prisma.friendRequest.update({
        where: { id: existing.id },
        data: { ...data, createdAt: new Date() },
        include: { requester: true, recipient: true },
      })
    : await prisma.friendRequest.create({ data, include: { requester: true, recipient: true } });

  return { accepted: false, request: requestView(row, userId) };
}

export async function acceptFriendRequest(userId: bigint, requestId: bigint) {
  const row = await prisma.friendRequest.findUnique({
    where: { id: requestId },
    include: { requester: true, recipient: true },
  });
  if (!row) throw notFound('REQUEST_NOT_FOUND', 'That friend request was not found.');
  return acceptRequestRow(row, userId);
}

export async function declineFriendRequest(userId: bigint, requestId: bigint) {
  const row = await prisma.friendRequest.findUnique({ where: { id: requestId } });
  if (!row || row.status !== 'pending') {
    throw notFound('REQUEST_NOT_FOUND', 'That friend request was not found.');
  }
  if (row.recipientId !== userId) {
    throw forbidden('NOT_REQUEST_RECIPIENT', 'Only the recipient can decline this request.');
  }
  await prisma.friendRequest.update({ where: { id: row.id }, data: { status: 'declined' } });
  return { ok: true };
}

export async function removeFriend(userId: bigint, friendId: bigint) {
  if (userId === friendId) throw badRequest('CANNOT_REMOVE_SELF', 'You cannot remove yourself.');
  const keys = pair(userId, friendId);
  const friendship = await prisma.friendship.findUnique({
    where: { friendship_pair_uq: { userAId: keys.userAId, userBId: keys.userBId } },
  });
  if (!friendship) throw notFound('FRIEND_NOT_FOUND', 'That friend was not found.');
  await prisma.friendship.delete({ where: { id: friendship.id } });
}

type ConversationWithParticipants = Prisma.ConversationGetPayload<{
  include: { participants: true };
}>;

async function participantConversation(conversationId: bigint, userId: bigint) {
  const conversation = await prisma.conversation.findUnique({
    where: { id: conversationId },
    include: { participants: true },
  });
  // Do not reveal whether a conversation exists to a non-participant.
  if (!conversation || !conversation.participants.some((entry) => entry.userId === userId)) {
    throw notFound('CONVERSATION_NOT_FOUND', 'That conversation was not found.');
  }
  return conversation;
}

function otherParticipant(conversation: ConversationWithParticipants, userId: bigint) {
  const other = conversation.participants.find((entry) => entry.userId !== userId);
  if (!other) throw notFound('CONVERSATION_NOT_FOUND', 'That conversation was not found.');
  return other;
}

export async function listConversations(userId: bigint) {
  const conversations = await prisma.conversation.findMany({
    where: { participants: { some: { userId } } },
    include: {
      participants: { include: { user: true } },
      messages: { take: 1, orderBy: { createdAt: 'desc' } },
    },
    orderBy: { updatedAt: 'desc' },
  });

  return {
    conversations: conversations.map((conversation) => {
      const me = conversation.participants.find((entry) => entry.userId === userId);
      const other = conversation.participants.find((entry) => entry.userId !== userId);
      const friend = other ? socialUser(other.user) : null;
      if (!me || !friend) {
        // A corrupted conversation must not leak another user's row.
        throw notFound('CONVERSATION_NOT_FOUND', 'That conversation was not found.');
      }
      const lastMessage = conversation.messages[0];
      return {
        id: id(conversation.id),
        friend,
        lastMessage: lastMessage ? mapMessage(lastMessage) : null,
        unreadCount: me.unreadCount,
        updatedAt: conversation.updatedAt,
      };
    }),
  };
}

export async function createConversation(
  userId: bigint,
  friendId: bigint,
): Promise<{ conversation: { id: number; friend: ReturnType<typeof socialUser> } }> {
  if (userId === friendId) throw badRequest('CANNOT_CHAT_SELF', 'You cannot chat with yourself.');
  const keys = pair(userId, friendId);
  const friendship = await prisma.friendship.findUnique({
    where: { friendship_pair_uq: { userAId: keys.userAId, userBId: keys.userBId } },
  });
  if (!friendship) throw forbidden('NOT_FRIENDS', 'Start a conversation after becoming friends.');

  const target = await prisma.user.findFirst({
    where: { id: friendId, deletedAt: null },
  });
  if (!target) throw notFound('USER_NOT_FOUND', 'That friend was not found.');

  const conversation = await prisma.conversation.upsert({
    where: {
      conversation_pair_uq: { userLowId: keys.userLowId, userHighId: keys.userHighId },
    },
    create: {
      ...keys,
      participants: {
        create: [{ userId }, { userId: friendId }],
      },
    },
    update: {},
    include: { participants: { include: { user: true } } },
  });

  const other = conversation.participants.find((entry) => entry.userId === friendId);
  if (!other) throw notFound('CONVERSATION_NOT_FOUND', 'That conversation was not found.');
  const friend = socialUser(other.user);
  return { conversation: { id: id(conversation.id), friend } };
}

export async function listMessages(
  userId: bigint,
  conversationId: bigint,
  before: bigint | undefined,
  limit: number,
) {
  await participantConversation(conversationId, userId);
  const messages = await prisma.message.findMany({
    where: {
      conversationId,
      ...(before ? { id: { lt: before } } : {}),
    },
    orderBy: { createdAt: 'desc' },
    take: limit,
  });
  return { messages: messages.reverse().map(mapMessage) };
}

export async function sendMessage(userId: bigint, conversationId: bigint, input: SendMessageInput) {
  const conversation = await participantConversation(conversationId, userId);
  const recipient = otherParticipant(conversation, userId);

  const message = await prisma.$transaction(async (tx) => {
    const created = await tx.message.create({
      data: {
        conversationId,
        senderId: userId,
        body: input.body ?? '',
        kind: input.kind,
        payload: input.payload as Prisma.InputJsonValue,
      },
    });
    await tx.conversation.update({
      where: { id: conversationId },
      data: { updatedAt: new Date() },
    });
    await tx.conversationRead.update({
      where: {
        conversationId_userId: { conversationId, userId: recipient.userId },
      },
      data: { unreadCount: { increment: 1 } },
    });
    return created;
  });

  return { message: mapMessage(message) };
}

export async function markRead(userId: bigint, conversationId: bigint) {
  await participantConversation(conversationId, userId);
  await prisma.conversationRead.update({
    where: { conversationId_userId: { conversationId, userId } },
    data: { unreadCount: 0, lastReadAt: new Date() },
  });
  return { ok: true };
}
