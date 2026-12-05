import { internalMutation, internalQuery } from "../_generated/server";
import type { MutationCtx } from "../_generated/server";
import { internal } from "../_generated/api";
import { apiArgs } from "../lib/args";
import {
  fail,
  isRecord,
  ok,
  raw,
  readNumber,
  readString,
  validationError,
} from "../lib/api";
import { displayName, requireUser, type Ctx } from "../lib/auth";
import { nextId } from "../lib/ids";
import { createNotification } from "../lib/notifications";
import { iso } from "../lib/time";
import type { Doc } from "../_generated/dataModel";

function socialUser(user: Doc<"users">) {
  return {
    id: user.id,
    name: user.name,
    displayName: displayName(user),
    nickname: user.nickname ?? null,
    countryCode: user.countryCode,
    totalXp: user.totalXp,
    levelNo: user.levelNo,
  };
}

function mapMessage(message: Doc<"messages">) {
  return {
    id: message.id,
    conversationId: message.conversationId,
    senderId: message.senderId,
    body: message.body,
    kind: message.kind,
    payload: message.payload ?? {},
    createdAt: iso(message.createdAt),
  };
}

function pair(a: number, b: number) {
  return a < b
    ? { userAId: a, userBId: b, userLowId: a, userHighId: b }
    : { userAId: b, userBId: a, userLowId: b, userHighId: a };
}

async function userById(ctx: Ctx, id: number) {
  return await ctx.db
    .query("users")
    .withIndex("by_numeric_id", (q) => q.eq("id", id))
    .unique();
}

async function friendshipBetween(ctx: Ctx, a: number, b: number) {
  const keys = pair(a, b);
  return await ctx.db
    .query("friendships")
    .withIndex("by_pair", (q) =>
      q.eq("userAId", keys.userAId).eq("userBId", keys.userBId),
    )
    .unique();
}

/** Stores the in-app notification and asks FCM to deliver it in the background. */
async function notifyFriendEvent(
  ctx: MutationCtx,
  input: {
    userId: number;
    type: "friend_request" | "friend_accepted";
    title: string;
    body: string;
    requestId: number;
  },
) {
  await createNotification(ctx, {
    userId: input.userId,
    type: input.type,
    title: input.title,
    body: input.body,
    route: "/friends",
    data: { requestId: input.requestId },
  });
  await ctx.scheduler.runAfter(0, internal.api.notifications.push, {
    userId: input.userId,
    title: input.title,
    body: input.body,
    route: "/friends",
    type: input.type,
  });
}

async function requestView(ctx: Ctx, row: Doc<"friendRequests">, viewerId: number) {
  const outgoing = row.requesterId === viewerId;
  const otherId = outgoing ? row.recipientId : row.requesterId;
  const other = await userById(ctx, otherId);
  return {
    id: row.id,
    direction: outgoing ? ("outgoing" as const) : ("incoming" as const),
    status: row.status,
    createdAt: iso(row.createdAt),
    user: other ? socialUser(other) : null,
  };
}

async function participantConversation(
  ctx: Ctx,
  conversationId: number,
  userId: number,
) {
  const row = await ctx.db
    .query("conversations")
    .filter((q) => q.eq(q.field("id"), conversationId))
    .unique();
  if (!row) return null;
  if (row.userLowId !== userId && row.userHighId !== userId) return null;
  return row;
}

async function otherUserId(
  conversation: Doc<"conversations">,
  userId: number,
): Promise<number | null> {
  if (conversation.userLowId === userId) return conversation.userHighId;
  if (conversation.userHighId === userId) return conversation.userLowId;
  return null;
}

async function ensureReadRow(
  ctx: Parameters<typeof nextId>[0],
  conversationId: number,
  userId: number,
): Promise<Doc<"conversationReads">> {
  const existing = await ctx.db
    .query("conversationReads")
    .withIndex("by_pair", (q) =>
      q.eq("conversationId", conversationId).eq("userId", userId),
    )
    .unique();
  if (existing) return existing;
  const id = await ctx.db.insert("conversationReads", {
    conversationId,
    userId,
    unreadCount: 0,
    createdAt: Date.now(),
  });
  return (await ctx.db.get(id))!;
}

export const friends = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const me = auth.user.id;

    const friendships = await ctx.db.query("friendships").collect();
    const mine = friendships
      .filter((row) => row.userAId === me || row.userBId === me)
      .sort((a, b) => b.createdAt - a.createdAt);
    const friendRows = [];
    for (const row of mine) {
      const other = await userById(
        ctx,
        row.userAId === me ? row.userBId : row.userAId,
      );
      if (other) friendRows.push(socialUser(other));
    }

    const requests = await ctx.db.query("friendRequests").collect();
    const pending = requests
      .filter(
        (row) =>
          row.status === "pending" &&
          (row.requesterId === me || row.recipientId === me),
      )
      .sort((a, b) => b.createdAt - a.createdAt);

    return raw({
      friends: friendRows,
      requests: await Promise.all(
        pending.map((row) => requestView(ctx, row, me)),
      ),
    });
  },
});

export const addFriend = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const me = auth.user;
    const input = isRecord(args.body) ? args.body : {};
    const handle = readString(input.handle)?.trim();
    if (!handle || handle.length < 2) {
      return validationError("Enter a nickname or email address.");
    }

    const allUsers = await ctx.db.query("users").collect();
    const target = allUsers.find(
      (user) =>
        !user.deletedAt &&
        (user.nickname?.toLowerCase() === handle.toLowerCase() ||
          user.email.toLowerCase() === handle.toLowerCase()),
    );
    if (!target) {
      return fail(
        404,
        "USER_NOT_FOUND",
        "No traveller uses that handle.",
      );
    }
    if (target.id === me.id) {
      return fail(400, "CANNOT_ADD_SELF", "You cannot add yourself as a friend.");
    }

    const keys = pair(me.id, target.id);
    const friendship = await friendshipBetween(ctx, me.id, target.id);
    if (friendship) {
      return raw({ accepted: true, friend: socialUser(target) });
    }

    const existing = await ctx.db
      .query("friendRequests")
      .withIndex("by_pair", (q) =>
        q.eq("userLowId", keys.userLowId).eq("userHighId", keys.userHighId),
      )
      .unique();

    if (existing && existing.status === "pending") {
      if (existing.recipientId === me.id && existing.requesterId === target.id) {
        const now = Date.now();
        await ctx.db.insert("friendships", {
          id: await nextId(ctx, "friendships"),
          userAId: keys.userAId,
          userBId: keys.userBId,
          createdAt: now,
        });
        await ctx.db.patch(existing._id, {
          status: "accepted",
          updatedAt: now,
        });
        await notifyFriendEvent(ctx, {
          userId: target.id,
          type: "friend_accepted",
          title: "Friend request accepted",
          body: `${displayName(me)} accepted your friend request.`,
          requestId: existing.id,
        });
        return raw({ accepted: true, friend: socialUser(target) });
      }
      return raw({
        accepted: false,
        request: await requestView(ctx, existing, me.id),
      });
    }

    const now = Date.now();
    let row: Doc<"friendRequests">;
    if (existing) {
      await ctx.db.patch(existing._id, {
        requesterId: me.id,
        recipientId: target.id,
        status: "pending",
        createdAt: now,
        updatedAt: now,
      });
      row = (await ctx.db.get(existing._id))!;
    } else {
      const id = await ctx.db.insert("friendRequests", {
        id: await nextId(ctx, "friendRequests"),
        requesterId: me.id,
        recipientId: target.id,
        userLowId: keys.userLowId,
        userHighId: keys.userHighId,
        status: "pending",
        createdAt: now,
        updatedAt: now,
      });
      row = (await ctx.db.get(id))!;
    }
    await notifyFriendEvent(ctx, {
      userId: target.id,
      type: "friend_request",
      title: "New friend request",
      body: `${displayName(me)} wants to be your friend.`,
      requestId: row.id,
    });
    return raw({ accepted: false, request: await requestView(ctx, row, me.id) });
  },
});

export const acceptRequest = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const me = auth.user;
    const id = readNumber(isRecord(args.query) ? args.query.id : undefined);
    if (!id) return fail(404, "REQUEST_NOT_FOUND", "That friend request was not found.");
    const request = await ctx.db
      .query("friendRequests")
      .filter((q) => q.eq(q.field("id"), id))
      .unique();
    if (!request || request.status !== "pending") {
      return fail(
        404,
        "REQUEST_NOT_FOUND",
        "That request is no longer pending.",
      );
    }
    if (request.recipientId !== me.id) {
      return fail(
        403,
        "NOT_REQUEST_RECIPIENT",
        "Only the recipient can accept this request.",
      );
    }
    const keys = pair(request.requesterId, request.recipientId);
    const existing = await friendshipBetween(
      ctx,
      keys.userAId,
      keys.userBId,
    );
    if (!existing) {
      await ctx.db.insert("friendships", {
        id: await nextId(ctx, "friendships"),
        userAId: keys.userAId,
        userBId: keys.userBId,
        createdAt: Date.now(),
      });
    }
    await ctx.db.patch(request._id, {
      status: "accepted",
      updatedAt: Date.now(),
    });
    const requester = await userById(ctx, request.requesterId);
    if (requester) {
      await notifyFriendEvent(ctx, {
        userId: requester.id,
        type: "friend_accepted",
        title: "Friend request accepted",
        body: `${displayName(me)} accepted your friend request.`,
        requestId: request.id,
      });
    }
    return raw({
      accepted: true,
      friend: requester ? socialUser(requester) : null,
    });
  },
});

export const declineRequest = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const id = readNumber(isRecord(args.query) ? args.query.id : undefined);
    if (!id) return fail(404, "REQUEST_NOT_FOUND", "That friend request was not found.");
    const request = await ctx.db
      .query("friendRequests")
      .filter((q) => q.eq(q.field("id"), id))
      .unique();
    if (!request || request.status !== "pending") {
      return fail(404, "REQUEST_NOT_FOUND", "That friend request was not found.");
    }
    if (request.recipientId !== auth.user.id) {
      return fail(
        403,
        "NOT_REQUEST_RECIPIENT",
        "Only the recipient can decline this request.",
      );
    }
    await ctx.db.patch(request._id, {
      status: "declined",
      updatedAt: Date.now(),
    });
    return raw({ ok: true });
  },
});

export const removeFriend = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const friendId = readNumber(isRecord(args.query) ? args.query.id : undefined);
    if (!friendId) return fail(404, "FRIEND_NOT_FOUND", "That friend was not found.");
    if (friendId === auth.user.id) {
      return fail(400, "CANNOT_REMOVE_SELF", "You cannot remove yourself.");
    }
    const friendship = await friendshipBetween(ctx, auth.user.id, friendId);
    if (!friendship) {
      return fail(404, "FRIEND_NOT_FOUND", "That friend was not found.");
    }
    await ctx.db.delete(friendship._id);
    return raw({ ok: true });
  },
});

export const conversations = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const me = auth.user.id;
    const all = await ctx.db.query("conversations").collect();
    const mine = all
      .filter((row) => row.userLowId === me || row.userHighId === me)
      .sort((a, b) => b.updatedAt - a.updatedAt);

    const views = [];
    for (const conversation of mine) {
      const otherId = (await otherUserId(conversation, me))!;
      const friend = await userById(ctx, otherId);
      if (!friend) continue;
      const last = await ctx.db
        .query("messages")
        .withIndex("by_conversation", (q) =>
          q.eq("conversationId", conversation.id),
        )
        .order("desc")
        .first();
      const read = await ctx.db
        .query("conversationReads")
        .withIndex("by_pair", (q) =>
          q.eq("conversationId", conversation.id).eq("userId", me),
        )
        .unique();
      views.push({
        id: conversation.id,
        friend: socialUser(friend),
        lastMessage: last ? mapMessage(last) : null,
        unreadCount: read?.unreadCount ?? 0,
        updatedAt: iso(conversation.updatedAt),
      });
    }
    return raw({ conversations: views });
  },
});

export const startConversation = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const input = isRecord(args.body) ? args.body : {};
    const friendId = readNumber(input.friendId) ?? readNumber(input.userId);
    if (!friendId) return validationError("Provide a friendId.");
    if (friendId === auth.user.id) {
      return fail(400, "CANNOT_CHAT_SELF", "You cannot chat with yourself.");
    }
    const keys = pair(auth.user.id, friendId);
    const friendship = await friendshipBetween(ctx, auth.user.id, friendId);
    if (!friendship) {
      return fail(
        403,
        "NOT_FRIENDS",
        "Start a conversation after becoming friends.",
      );
    }
    const target = await userById(ctx, friendId);
    if (!target || target.deletedAt) {
      return fail(404, "USER_NOT_FOUND", "That friend was not found.");
    }
    let conversation = await ctx.db
      .query("conversations")
      .withIndex("by_pair", (q) =>
        q.eq("userLowId", keys.userLowId).eq("userHighId", keys.userHighId),
      )
      .unique();
    if (!conversation) {
      const now = Date.now();
      const id = await ctx.db.insert("conversations", {
        id: await nextId(ctx, "conversations"),
        userLowId: keys.userLowId,
        userHighId: keys.userHighId,
        createdAt: now,
        updatedAt: now,
      });
      conversation = (await ctx.db.get(id))!;
      await ensureReadRow(ctx, conversation.id, auth.user.id);
      await ensureReadRow(ctx, conversation.id, friendId);
    }
    return raw({
      conversation: { id: conversation.id, friend: socialUser(target) },
    });
  },
});

export const messages = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const conversationId = readNumber(query.id);
    if (!conversationId) {
      return fail(404, "CONVERSATION_NOT_FOUND", "That conversation was not found.");
    }
    const conversation = await participantConversation(
      ctx,
      conversationId,
      auth.user.id,
    );
    if (!conversation) {
      return fail(404, "CONVERSATION_NOT_FOUND", "That conversation was not found.");
    }
    const before = readNumber(query.before);
    const rawLimit = readNumber(query.limit);
    const limit =
      rawLimit && rawLimit >= 1 ? Math.min(Math.floor(rawLimit), 50) : 30;
    const rows = await ctx.db
      .query("messages")
      .withIndex("by_conversation", (q) =>
        q.eq("conversationId", conversationId),
      )
      .collect();
    const filtered = before
      ? rows.filter((message) => message.id < before)
      : rows;
    filtered.sort((a, b) => b.createdAt - a.createdAt);
    const sliced = filtered.slice(0, limit).reverse();
    return raw({ messages: sliced.map(mapMessage) });
  },
});

export const sendMessage = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const conversationId = readNumber(query.id);
    if (!conversationId) {
      return fail(404, "CONVERSATION_NOT_FOUND", "That conversation was not found.");
    }
    const conversation = await participantConversation(
      ctx,
      conversationId,
      auth.user.id,
    );
    if (!conversation) {
      return fail(404, "CONVERSATION_NOT_FOUND", "That conversation was not found.");
    }
    const recipientId = (await otherUserId(conversation, auth.user.id))!;
    const input = isRecord(args.body) ? args.body : {};
    const kind = input.kind === "share" ? "share" : "text";
    const bodyText = readString(input.body)?.trim() ?? "";
    const payload = isRecord(input.payload) ? input.payload : {};

    if (kind === "text" && !bodyText) {
      return validationError("A message needs text.", {
        body: ["A message needs text."],
      });
    }
    if (
      kind === "share" &&
      (typeof payload.type !== "string" ||
        typeof payload.id !== "number" ||
        typeof payload.title !== "string")
    ) {
      return validationError("A shared item needs type, id and title.", {
        payload: ["A shared item needs type, id and title."],
      });
    }

    const now = Date.now();
    const id = await ctx.db.insert("messages", {
      id: await nextId(ctx, "messages"),
      conversationId,
      senderId: auth.user.id,
      body: bodyText,
      kind,
      payload,
      createdAt: now,
    });
    await ctx.db.patch(conversation._id, { updatedAt: now });
    const read = await ensureReadRow(ctx, conversationId, recipientId);
    await ctx.db.patch(read._id, { unreadCount: read.unreadCount + 1 });
    const message = (await ctx.db.get(id))!;
    return raw({ message: mapMessage(message) });
  },
});

export const markRead = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const conversationId = readNumber(
      isRecord(args.query) ? args.query.id : undefined,
    );
    if (!conversationId) {
      return fail(404, "CONVERSATION_NOT_FOUND", "That conversation was not found.");
    }
    const conversation = await participantConversation(
      ctx,
      conversationId,
      auth.user.id,
    );
    if (!conversation) {
      return fail(404, "CONVERSATION_NOT_FOUND", "That conversation was not found.");
    }
    const read = await ensureReadRow(ctx, conversationId, auth.user.id);
    await ctx.db.patch(read._id, {
      unreadCount: 0,
      lastReadAt: Date.now(),
    });
    return raw({ ok: true });
  },
});
