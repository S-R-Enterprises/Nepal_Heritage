import { badRequest, forbidden, notFound, ok } from "../lib/errors";
import { requireUser } from "../lib/auth";
import { socialUser } from "../lib/maps";
import { iso, now } from "../lib/time";
import { nextId } from "../lib/ids";
import { asObject, assertKeys, optInt, optString, qString, reqEnum, reqInt, reqString } from "../lib/validate";
import type { MutationHandler, QueryHandler } from "./types";

function pair(a: number, b: number) {
  const low = Math.min(a, b);
  const high = Math.max(a, b);
  return { userAId: low, userBId: high, userLowId: low, userHighId: high };
}

async function userById(ctx: any, id: number) {
  return await ctx.db
    .query("users")
    .withIndex("by_legacyId", (q: any) => q.eq("id", id))
    .unique();
}

function mapMessage(message: any) {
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

async function requestView(ctx: any, row: any, viewerId: number) {
  const outgoing = row.requesterId === viewerId;
  const other = await userById(ctx, outgoing ? row.recipientId : row.requesterId);
  return {
    id: row.id,
    direction: outgoing ? "outgoing" : "incoming",
    status: row.status,
    createdAt: iso(row.createdAt),
    user: other ? socialUser(other) : null,
  };
}

async function acceptRequestRow(ctx: any, row: any, userId: number) {
  if (row.status !== "pending") {
    throw notFound("REQUEST_NOT_FOUND", "That request is no longer pending.");
  }
  if (row.recipientId !== userId) {
    throw forbidden("NOT_REQUEST_RECIPIENT", "Only the recipient can accept this request.");
  }
  const keys = pair(row.requesterId, row.recipientId);
  const existing = await ctx.db
    .query("friendships")
    .withIndex("by_pair", (q: any) => q.eq("userAId", keys.userAId).eq("userBId", keys.userBId))
    .unique();
  if (!existing) {
    await ctx.db.insert("friendships", {
      id: await nextId(ctx),
      userAId: keys.userAId,
      userBId: keys.userBId,
      createdAt: now(),
    });
  }
  await ctx.db.patch(row._id, { status: "accepted", updatedAt: now() });
  const requester = await userById(ctx, row.requesterId);
  return { accepted: true, friend: requester ? socialUser(requester) : null };
}

/** GET /friends */
export const friends: QueryHandler = async ({ ctx, user }) => {
  const current = requireUser(user);
  const friendships = await ctx.db.query("friendships").collect();
  const mine = friendships.filter(
    (row) => row.userAId === current.id || row.userBId === current.id,
  );
  mine.sort((a, b) => b.createdAt - a.createdAt);

  const friendRows = [];
  for (const row of mine) {
    const other = await userById(ctx, row.userAId === current.id ? row.userBId : row.userAId);
    if (other) friendRows.push(socialUser(other));
  }

  const requests = await ctx.db.query("friendRequests").collect();
  const pending = requests.filter(
    (row) =>
      row.status === "pending" &&
      (row.requesterId === current.id || row.recipientId === current.id),
  );
  pending.sort((a, b) => b.createdAt - a.createdAt);

  const requestRows = [];
  for (const row of pending) requestRows.push(await requestView(ctx, row, current.id));
  return ok({ friends: friendRows, requests: requestRows });
};

/** POST /friends/requests */
export const addFriend: MutationHandler = async ({ ctx, user, body }) => {
  const current = requireUser(user);
  const input = asObject(body);
  assertKeys(input, ["handle"]);
  const handle = reqString(input.handle, "handle", 2, 255).toLowerCase();

  const users = await ctx.db.query("users").collect();
  const target = users.find(
    (row) =>
      !row.deletedAt &&
      ((row.nickname ?? "").toLowerCase() === handle || row.email.toLowerCase() === handle),
  );
  if (!target) throw notFound("USER_NOT_FOUND", "No traveller uses that handle.");
  if (target.id === current.id) {
    throw badRequest("CANNOT_ADD_SELF", "You cannot add yourself as a friend.");
  }

  const keys = pair(current.id, target.id);
  const friendship = await ctx.db
    .query("friendships")
    .withIndex("by_pair", (q) => q.eq("userAId", keys.userAId).eq("userBId", keys.userBId))
    .unique();
  if (friendship) return ok({ accepted: true, friend: socialUser(target) });

  const existing = await ctx.db
    .query("friendRequests")
    .withIndex("by_pair", (q) => q.eq("userLowId", keys.userLowId).eq("userHighId", keys.userHighId))
    .unique();

  if (existing?.status === "pending") {
    if (existing.recipientId === current.id && existing.requesterId === target.id) {
      return ok(await acceptRequestRow(ctx, existing, current.id));
    }
    return ok({ accepted: false, request: await requestView(ctx, existing, current.id) });
  }

  const createdAt = now();
  let row = existing;
  if (row) {
    await ctx.db.patch(row._id, {
      requesterId: current.id,
      recipientId: target.id,
      status: "pending",
      createdAt,
      updatedAt: createdAt,
    });
    row = { ...row, requesterId: current.id, recipientId: target.id, status: "pending", createdAt };
  } else {
    const id = await nextId(ctx);
    const docId = await ctx.db.insert("friendRequests", {
      id,
      requesterId: current.id,
      recipientId: target.id,
      userLowId: keys.userLowId,
      userHighId: keys.userHighId,
      status: "pending",
      createdAt,
      updatedAt: createdAt,
    });
    row = await ctx.db.get(docId);
  }
  return ok({ accepted: false, request: await requestView(ctx, row, current.id) });
};

/** POST /friends/requests/:id/accept */
export const acceptFriendRequest: MutationHandler = async ({ ctx, user, params }) => {
  const current = requireUser(user);
  const row = await ctx.db
    .query("friendRequests")
    .withIndex("by_legacyId", (q) => q.eq("id", Number(params.id)))
    .unique();
  if (!row) throw notFound("REQUEST_NOT_FOUND", "That friend request was not found.");
  return ok(await acceptRequestRow(ctx, row, current.id));
};

/** POST /friends/requests/:id/decline */
export const declineFriendRequest: MutationHandler = async ({ ctx, user, params }) => {
  const current = requireUser(user);
  const row = await ctx.db
    .query("friendRequests")
    .withIndex("by_legacyId", (q) => q.eq("id", Number(params.id)))
    .unique();
  if (!row || row.status !== "pending") {
    throw notFound("REQUEST_NOT_FOUND", "That friend request was not found.");
  }
  if (row.recipientId !== current.id) {
    throw forbidden("NOT_REQUEST_RECIPIENT", "Only the recipient can decline this request.");
  }
  await ctx.db.patch(row._id, { status: "declined", updatedAt: now() });
  return ok({ ok: true });
};

/** DELETE /friends/:id */
export const removeFriend: MutationHandler = async ({ ctx, user, params }) => {
  const current = requireUser(user);
  const friendId = Number(params.id);
  if (current.id === friendId) {
    throw badRequest("CANNOT_REMOVE_SELF", "You cannot remove yourself.");
  }
  const keys = pair(current.id, friendId);
  const friendship = await ctx.db
    .query("friendships")
    .withIndex("by_pair", (q) => q.eq("userAId", keys.userAId).eq("userBId", keys.userBId))
    .unique();
  if (!friendship) throw notFound("FRIEND_NOT_FOUND", "That friend was not found.");
  await ctx.db.delete(friendship._id);
  return ok({ ok: true });
};

async function participantConversation(ctx: any, conversationId: number, userId: number) {
  const conversation = await ctx.db
    .query("conversations")
    .withIndex("by_legacyId", (q: any) => q.eq("id", conversationId))
    .unique();
  if (
    !conversation ||
    (conversation.userLowId !== userId && conversation.userHighId !== userId)
  ) {
    throw notFound("CONVERSATION_NOT_FOUND", "That conversation was not found.");
  }
  return conversation;
}

/** GET /conversations */
export const conversations: QueryHandler = async ({ ctx, user }) => {
  const current = requireUser(user);
  const rows = await ctx.db.query("conversations").collect();
  const mine = rows.filter(
    (row) => row.userLowId === current.id || row.userHighId === current.id,
  );
  mine.sort((a, b) => b.updatedAt - a.updatedAt);

  const data = [];
  for (const conversation of mine) {
    const friendId =
      conversation.userLowId === current.id ? conversation.userHighId : conversation.userLowId;
    const friend = await userById(ctx, friendId);
    if (!friend) continue;
    const last = await ctx.db
      .query("messages")
      .withIndex("by_conversation_createdAt", (q) =>
        q.eq("conversationId", conversation.id),
      )
      .order("desc")
      .first();
    const read = await ctx.db
      .query("conversationReads")
      .withIndex("by_conversation_user", (q) =>
        q.eq("conversationId", conversation.id).eq("userId", current.id),
      )
      .unique();
    data.push({
      id: conversation.id,
      friend: socialUser(friend),
      lastMessage: last ? mapMessage(last) : null,
      unreadCount: read?.unreadCount ?? 0,
      updatedAt: iso(conversation.updatedAt),
    });
  }
  return ok({ conversations: data });
};

/** POST /conversations */
export const createConversation: MutationHandler = async ({ ctx, user, body }) => {
  const current = requireUser(user);
  const input = asObject(body);
  assertKeys(input, ["friendId", "userId"]);
  const friendId = optInt(input.friendId ?? input.userId, "friendId", 1);
  if (!friendId) {
    throw badRequest("INVALID_FRIEND", "Provide a friend to chat with.");
  }
  if (friendId === current.id) {
    throw badRequest("CANNOT_CHAT_SELF", "You cannot chat with yourself.");
  }

  const keys = pair(current.id, friendId);
  const friendship = await ctx.db
    .query("friendships")
    .withIndex("by_pair", (q) => q.eq("userAId", keys.userAId).eq("userBId", keys.userBId))
    .unique();
  if (!friendship) {
    throw forbidden("NOT_FRIENDS", "Start a conversation after becoming friends.");
  }
  const target = await userById(ctx, friendId);
  if (!target || target.deletedAt) {
    throw notFound("USER_NOT_FOUND", "That friend was not found.");
  }

  let conversation = await ctx.db
    .query("conversations")
    .withIndex("by_pair", (q) => q.eq("userLowId", keys.userLowId).eq("userHighId", keys.userHighId))
    .unique();
  if (!conversation) {
    const createdAt = now();
    const docId = await ctx.db.insert("conversations", {
      id: await nextId(ctx),
      userLowId: keys.userLowId,
      userHighId: keys.userHighId,
      createdAt,
      updatedAt: createdAt,
    });
    conversation = await ctx.db.get(docId);
    for (const userId of [current.id, friendId]) {
      await ctx.db.insert("conversationReads", {
        id: await nextId(ctx),
        conversationId: conversation!.id,
        userId,
        unreadCount: 0,
        lastReadAt: null,
        createdAt,
      });
    }
  }

  return ok({ conversation: { id: conversation!.id, friend: socialUser(target) } });
};

/** GET /conversations/:id/messages */
export const messages: QueryHandler = async ({ ctx, user, params, query }) => {
  const current = requireUser(user);
  const conversationId = Number(params.id);
  await participantConversation(ctx, conversationId, current.id);
  const before = qString(query.before) ? Number(query.before) : undefined;
  const limit = Math.min(Math.max(Number(query.limit) || 30, 1), 50);

  let rows = await ctx.db
    .query("messages")
    .withIndex("by_conversation_createdAt", (q) => q.eq("conversationId", conversationId))
    .order("desc")
    .collect();
  if (before !== undefined && Number.isFinite(before)) {
    rows = rows.filter((row) => row.id < before);
  }
  const page = rows.slice(0, limit).reverse();
  return ok({ messages: page.map(mapMessage) });
};

/** POST /conversations/:id/messages */
export const sendMessage: MutationHandler = async ({ ctx, user, params, body }) => {
  const current = requireUser(user);
  const conversationId = Number(params.id);
  const conversation = await participantConversation(ctx, conversationId, current.id);
  const recipientId =
    conversation.userLowId === current.id ? conversation.userHighId : conversation.userLowId;

  const input = asObject(body);
  assertKeys(input, ["body", "kind", "payload"]);
  const kind = reqEnum(input.kind ?? "text", "kind", ["text", "share"] as const);
  const text = optString(input.body, "body", 0, 4000) ?? "";
  if (kind === "text" && text.length === 0) {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: [],
      fieldErrors: { body: ["A message needs text."] },
    });
  }
  let payload: unknown = {};
  if (kind === "share") {
    const share = asObject(input.payload, "payload");
    assertKeys(share, ["type", "id", "title"], "payload");
    payload = {
      type: reqEnum(share.type, "payload.type", ["site", "trek", "event", "gem"] as const),
      id: reqInt(share.id, "payload.id", 1),
      title: reqString(share.title, "payload.title", 1, 200),
    };
  } else if (input.payload !== undefined) {
    payload = input.payload ?? {};
  }

  const createdAt = now();
  const id = await nextId(ctx);
  await ctx.db.insert("messages", {
    id,
    conversationId,
    senderId: current.id,
    body: text,
    kind,
    payload,
    createdAt,
  });
  await ctx.db.patch(conversation._id, { updatedAt: createdAt });

  const read = await ctx.db
    .query("conversationReads")
    .withIndex("by_conversation_user", (q) =>
      q.eq("conversationId", conversationId).eq("userId", recipientId),
    )
    .unique();
  if (read) await ctx.db.patch(read._id, { unreadCount: read.unreadCount + 1 });
  else {
    await ctx.db.insert("conversationReads", {
      id: await nextId(ctx),
      conversationId,
      userId: recipientId,
      unreadCount: 1,
      lastReadAt: null,
      createdAt,
    });
  }

  return ok({ message: mapMessage({ id, conversationId, senderId: current.id, body: text, kind, payload, createdAt }) });
};

/** POST /conversations/:id/read */
export const markRead: MutationHandler = async ({ ctx, user, params }) => {
  const current = requireUser(user);
  const conversationId = Number(params.id);
  await participantConversation(ctx, conversationId, current.id);
  const read = await ctx.db
    .query("conversationReads")
    .withIndex("by_conversation_user", (q) =>
      q.eq("conversationId", conversationId).eq("userId", current.id),
    )
    .unique();
  if (read) await ctx.db.patch(read._id, { unreadCount: 0, lastReadAt: now() });
  return ok({ ok: true });
};
