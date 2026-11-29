import { beforeEach, describe, expect, it, vi } from 'vitest';

vi.mock('../src/db/prisma', () => ({
  prisma: {
    user: { findFirst: vi.fn(), findUnique: vi.fn(), findMany: vi.fn() },
    friendship: { findUnique: vi.fn(), findMany: vi.fn(), upsert: vi.fn(), delete: vi.fn() },
    friendRequest: {
      findUnique: vi.fn(),
      findMany: vi.fn(),
      create: vi.fn(),
      update: vi.fn(),
    },
    conversation: { findUnique: vi.fn(), findMany: vi.fn(), upsert: vi.fn(), update: vi.fn() },
    conversationRead: { update: vi.fn() },
    message: { create: vi.fn(), findMany: vi.fn() },
    $transaction: vi.fn(),
  },
}));

import { prisma } from '../src/db/prisma';
import { sendMessageSchema, sharePayloadSchema } from '../src/modules/social/social.schemas';
import {
  acceptFriendRequest,
  addFriend,
  createConversation,
  declineFriendRequest,
  listConversations,
  listFriends,
  listMessages,
  markRead,
  removeFriend,
  sendMessage,
} from '../src/modules/social/social.service';

const NOW = new Date('2026-11-25T10:00:00.000Z');

function user(id: number, name = 'Asha', nickname: string | null = 'asha') {
  return {
    id: BigInt(id),
    firebaseUid: `uid-${id}`,
    name,
    email: `${nickname ?? `user${id}`}@example.com`,
    phone: null,
    countryCode: 'NP',
    role: 'traveler' as const,
    nickname,
    username: nickname ?? `user${id}`,
    leaderboardOptIn: false,
    language: 'en' as const,
    totalXp: 240,
    levelNo: 3,
    createdAt: NOW,
    deletedAt: null,
  };
}

function friendship(id = 5, a = 2, b = 9) {
  return {
    id: BigInt(id),
    userAId: BigInt(a),
    userBId: BigInt(b),
    createdAt: NOW,
    userA: user(a),
    userB: user(b),
  };
}

function request(
  id: number,
  requesterId: number,
  recipientId: number,
  status: 'pending' | 'accepted' | 'declined' = 'pending',
) {
  const low = Math.min(requesterId, recipientId);
  const high = Math.max(requesterId, recipientId);
  return {
    id: BigInt(id),
    requesterId: BigInt(requesterId),
    recipientId: BigInt(recipientId),
    userLowId: BigInt(low),
    userHighId: BigInt(high),
    status,
    createdAt: NOW,
    updatedAt: NOW,
    requester: user(requesterId),
    recipient: user(recipientId),
  };
}

function conversation(id = 11, low = 2, high = 9) {
  return {
    id: BigInt(id),
    userLowId: BigInt(low),
    userHighId: BigInt(high),
    createdAt: NOW,
    updatedAt: NOW,
  };
}

function participant(conversationId: number, userId: number, unreadCount = 0) {
  return {
    conversationId: BigInt(conversationId),
    userId: BigInt(userId),
    unreadCount,
    lastReadAt: null,
    createdAt: NOW,
    user: user(userId),
  };
}

function message(id: number, conversationId: number, senderId: number, body: string) {
  return {
    id: BigInt(id),
    conversationId: BigInt(conversationId),
    senderId: BigInt(senderId),
    body,
    kind: 'text',
    payload: {},
    createdAt: NOW,
  };
}

beforeEach(() => {
  vi.resetAllMocks();
  vi.mocked(prisma.$transaction).mockImplementation(async (argument: never) => {
    if (Array.isArray(argument)) return Promise.all(argument);
    const callback = argument as (tx: typeof prisma) => unknown;
    return callback(prisma);
  });
});

describe('friend requests', () => {
  it('creates one pending request and never emits a BigInt', async () => {
    vi.mocked(prisma.user.findUnique).mockResolvedValue(user(9) as never);
    vi.mocked(prisma.friendship.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.friendRequest.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.friendRequest.create).mockResolvedValue(request(7, 2, 9) as never);

    const result = await addFriend(2n, { username: 'asha' });

    expect(result).toMatchObject({
      accepted: false,
      request: { id: 7, direction: 'outgoing', status: 'pending', user: { id: 9 } },
    });
    expect(prisma.friendRequest.create).toHaveBeenCalledWith({
      data: expect.objectContaining({
        requesterId: 2n,
        recipientId: 9n,
        userLowId: 2n,
        userHighId: 9n,
        status: 'pending',
      }),
      include: { requester: true, recipient: true },
    });
    expect(() => JSON.stringify(result)).not.toThrow();
  });

  it('accepts an incoming request immediately and creates the friendship', async () => {
    vi.mocked(prisma.user.findUnique).mockResolvedValue(user(9) as never);
    vi.mocked(prisma.friendship.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.friendRequest.findUnique).mockResolvedValue(request(7, 9, 2) as never);
    vi.mocked(prisma.friendRequest.update).mockResolvedValue(request(7, 9, 2, 'accepted') as never);

    const result = await addFriend(2n, { username: 'asha' });

    expect(result.accepted).toBe(true);
    expect(result.friend?.id).toBe(9);
    expect(prisma.friendship.upsert).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { friendship_pair_uq: { userAId: 2n, userBId: 9n } },
      }),
    );
  });

  it('reuses an outgoing pending request instead of inserting a duplicate', async () => {
    vi.mocked(prisma.user.findUnique).mockResolvedValue(user(9) as never);
    vi.mocked(prisma.friendship.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.friendRequest.findUnique).mockResolvedValue(request(7, 2, 9) as never);

    const result = await addFriend(2n, { username: 'asha' });

    expect(result).toMatchObject({
      accepted: false,
      request: { id: 7, direction: 'outgoing', status: 'pending', user: { id: 9 } },
    });
    expect(prisma.friendRequest.create).not.toHaveBeenCalled();
    expect(prisma.friendRequest.update).not.toHaveBeenCalled();
  });

  it('sends the request to the exact id chosen from search results', async () => {
    vi.mocked(prisma.user.findUnique).mockResolvedValue(user(9) as never);
    vi.mocked(prisma.friendship.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.friendRequest.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.friendRequest.create).mockResolvedValue(request(7, 2, 9) as never);

    const result = await addFriend(2n, { userId: 9n });

    expect(result).toMatchObject({
      request: { user: { id: 9, username: 'asha' } },
    });
    expect(prisma.user.findUnique).toHaveBeenCalledWith({ where: { id: 9n } });
  });

  it('refuses an ambiguous legacy handle instead of guessing a recipient', async () => {
    vi.mocked(prisma.user.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.user.findMany).mockResolvedValue([user(9), user(10)] as never);

    await expect(addFriend(2n, { handle: 'same@name.test' })).rejects.toMatchObject({
      status: 409,
      code: 'AMBIGUOUS_HANDLE',
    });
    expect(prisma.friendRequest.create).not.toHaveBeenCalled();
  });

  it('accepts a unique legacy nickname handle', async () => {
    vi.mocked(prisma.user.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.user.findMany).mockResolvedValue([user(9)] as never);
    vi.mocked(prisma.friendship.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.friendRequest.findUnique).mockResolvedValue(null);
    vi.mocked(prisma.friendRequest.create).mockResolvedValue(request(7, 2, 9) as never);

    await expect(addFriend(2n, { handle: 'asha' })).resolves.toMatchObject({
      request: { user: { id: 9 } },
    });
  });

  it('only lets the recipient accept or decline', async () => {
    vi.mocked(prisma.friendRequest.findUnique).mockResolvedValue(request(7, 2, 9) as never);

    await expect(acceptFriendRequest(2n, 7n)).rejects.toMatchObject({ status: 403 });
    await expect(declineFriendRequest(2n, 7n)).rejects.toMatchObject({ status: 403 });

    vi.mocked(prisma.friendRequest.findUnique).mockResolvedValue(request(7, 9, 2) as never);
    await expect(declineFriendRequest(2n, 7n)).resolves.toEqual({ ok: true });
  });

  it('lists friends and requests with direction and numeric ids', async () => {
    vi.mocked(prisma.friendship.findMany).mockResolvedValue([friendship()] as never);
    vi.mocked(prisma.friendRequest.findMany).mockResolvedValue([request(7, 9, 2)] as never);

    const data = await listFriends(2n);

    expect(data.friends[0]).toMatchObject({ id: 9, displayName: 'asha', totalXp: 240 });
    expect(data.requests[0]).toMatchObject({ id: 7, direction: 'incoming', status: 'pending' });
    expect(data.requests[0]?.user.id).toBe(9);
    expect(() => JSON.stringify(data)).not.toThrow();
  });

  it('removes a friend by canonical pair', async () => {
    vi.mocked(prisma.friendship.findUnique).mockResolvedValue(friendship() as never);
    await removeFriend(9n, 2n);
    expect(prisma.friendship.delete).toHaveBeenCalledWith({ where: { id: 5n } });
  });
});

describe('conversations', () => {
  it('starts (or reuses) a conversation with friendId and returns friend aliases', async () => {
    vi.mocked(prisma.friendship.findUnique).mockResolvedValue(friendship() as never);
    vi.mocked(prisma.user.findFirst).mockResolvedValue(user(9) as never);
    vi.mocked(prisma.conversation.upsert).mockResolvedValue({
      ...conversation(),
      participants: [participant(11, 2), participant(11, 9)],
    } as never);

    const result = await createConversation(2n, 9n);

    expect(result.conversation.id).toBe(11);
    expect(result.conversation.id).toBe(11);
    expect(result.conversation.friend).toMatchObject({ id: 9, displayName: 'asha' });
    expect(result.conversation).not.toHaveProperty('otherUser');
    expect(prisma.conversation.upsert).toHaveBeenCalledWith(
      expect.objectContaining({
        where: {
          conversation_pair_uq: { userLowId: 2n, userHighId: 9n },
        },
      }),
    );
  });

  it('refuses to chat with someone who is not a friend', async () => {
    vi.mocked(prisma.friendship.findUnique).mockResolvedValue(null);
    await expect(createConversation(2n, 9n)).rejects.toMatchObject({ status: 403 });
  });

  it('lists conversations with friend, last message and unread count', async () => {
    vi.mocked(prisma.conversation.findMany).mockResolvedValue([
      {
        ...conversation(),
        participants: [participant(11, 2, 2), participant(11, 9)],
        messages: [message(31, 11, 9, 'Namaste')],
      },
    ] as never);

    const { conversations } = await listConversations(2n);

    expect(conversations[0]).toMatchObject({
      id: 11,
      unreadCount: 2,
      lastMessage: { id: 31, body: 'Namaste', senderId: 9 },
    });
    expect(conversations[0]?.friend.id).toBe(9);
    expect(conversations[0]).not.toHaveProperty('otherUser');
  });

  it('returns null for a conversation with no messages', async () => {
    vi.mocked(prisma.conversation.findMany).mockResolvedValue([
      { ...conversation(), participants: [participant(11, 2), participant(11, 9)], messages: [] },
    ] as never);

    const { conversations } = await listConversations(2n);

    expect(conversations[0]?.lastMessage).toBeNull();
  });

  it('paginates messages with before and returns them in order', async () => {
    vi.mocked(prisma.conversation.findUnique).mockResolvedValue({
      ...conversation(),
      participants: [participant(11, 2), participant(11, 9)],
    } as never);
    vi.mocked(prisma.message.findMany).mockResolvedValue([
      message(32, 11, 2, 'second'),
      message(31, 11, 9, 'first'),
    ] as never);

    const result = await listMessages(2n, 11n, 33n, 30);

    expect(result.messages.map((item) => item.id)).toEqual([31, 32]);
    expect(prisma.message.findMany).toHaveBeenCalledWith(
      expect.objectContaining({ where: { conversationId: 11n, id: { lt: 33n } }, take: 30 }),
    );
  });

  it('persists a share payload and increments the recipient unread count', async () => {
    const parsed = sendMessageSchema.parse({
      kind: 'share',
      payload: { type: 'site', id: 4, title: 'Patan Durbar Square' },
    });
    vi.mocked(prisma.conversation.findUnique).mockResolvedValue({
      ...conversation(),
      participants: [participant(11, 2), participant(11, 9)],
    } as never);
    vi.mocked(prisma.message.create).mockResolvedValue({
      ...message(40, 11, 2, ''),
      kind: 'share',
      payload: parsed.payload,
    } as never);

    const { message: created } = await sendMessage(2n, 11n, parsed);

    expect(created).toMatchObject({ id: 40, kind: 'share' });
    expect(created.payload).toEqual({ type: 'site', id: 4, title: 'Patan Durbar Square' });
    expect(prisma.conversationRead.update).toHaveBeenCalledWith({
      where: { conversationId_userId: { conversationId: 11n, userId: 9n } },
      data: { unreadCount: { increment: 1 } },
    });
  });

  it('blocks non-participants and resets unread on read', async () => {
    vi.mocked(prisma.conversation.findUnique).mockResolvedValue({
      ...conversation(),
      participants: [participant(11, 2), participant(11, 9)],
    } as never);
    await expect(
      sendMessage(7n, 11n, { body: 'hi', kind: 'text', payload: {} }),
    ).rejects.toMatchObject({ status: 404 });

    await expect(markRead(2n, 11n)).resolves.toEqual({ ok: true });
    expect(prisma.conversationRead.update).toHaveBeenCalledWith({
      where: { conversationId_userId: { conversationId: 11n, userId: 2n } },
      data: { unreadCount: 0, lastReadAt: expect.any(Date) },
    });
  });
});

describe('share validation', () => {
  it('requires type, id and title for shares and text for plain messages', () => {
    expect(sharePayloadSchema.safeParse({ type: 'trek', id: 3, title: 'ABC' }).success).toBe(true);
    expect(sharePayloadSchema.safeParse({ type: 'gem', id: 'x', title: 'View' }).success).toBe(
      false,
    );
    expect(sendMessageSchema.safeParse({ kind: 'text', body: '' }).success).toBe(false);
    expect(sendMessageSchema.safeParse({ kind: 'text', body: 'hello' }).success).toBe(true);
  });
});
