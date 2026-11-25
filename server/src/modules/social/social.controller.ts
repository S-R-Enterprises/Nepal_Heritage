import type { Request, Response } from 'express';
import type { z } from 'zod';
import { badRequest, unauthorized } from '../../common/errors/AppError';
import { asyncHandler } from '../../common/utils/asyncHandler';
import type {
  addFriendSchema,
  conversationIdParam,
  createConversationSchema,
  messagesQuery,
  requestIdParam,
  sendMessageSchema,
} from './social.schemas';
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
} from './social.service';

function requireUser(req: Request) {
  if (!req.user) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  return req.user;
}

function paramId<T extends { id: bigint | string | number }>(req: Request): bigint {
  // The route's `validate` middleware normally coerces this; coercing here too
  // keeps the controller safe when called directly (e.g. in unit tests).
  return BigInt((req.params as unknown as T).id);
}

export const friends = asyncHandler(async (req: Request, res: Response) => {
  const data = await listFriends(requireUser(req).id);
  res.json({ data, ...data });
});

export const add = asyncHandler(async (req: Request, res: Response) => {
  const body = req.body as z.infer<typeof addFriendSchema>;
  const result = await addFriend(requireUser(req).id, body.handle);
  res.json({ data: result, ...result });
});

export const acceptRequest = asyncHandler(async (req: Request, res: Response) => {
  const result = await acceptFriendRequest(
    requireUser(req).id,
    paramId<z.infer<typeof requestIdParam>>(req),
  );
  res.json({ data: result, ...result });
});

export const declineRequest = asyncHandler(async (req: Request, res: Response) => {
  const result = await declineFriendRequest(
    requireUser(req).id,
    paramId<z.infer<typeof requestIdParam>>(req),
  );
  res.json({ data: result, ...result });
});

export const remove = asyncHandler(async (req: Request, res: Response) => {
  await removeFriend(requireUser(req).id, paramId<z.infer<typeof requestIdParam>>(req));
  res.status(204).send();
});

export const conversations = asyncHandler(async (req: Request, res: Response) => {
  const data = await listConversations(requireUser(req).id);
  res.json({ data, ...data });
});

export const startConversation = asyncHandler(async (req: Request, res: Response) => {
  const body = req.body as z.infer<typeof createConversationSchema>;
  const friendId = body.friendId ?? body.userId;
  if (!friendId) throw badRequest('INVALID_FRIEND', 'Provide a friend to chat with.');
  const result = await createConversation(requireUser(req).id, BigInt(friendId));
  res.json({ data: result, ...result });
});

export const messages = asyncHandler(async (req: Request, res: Response) => {
  const query = req.query as unknown as z.infer<typeof messagesQuery>;
  const data = await listMessages(
    requireUser(req).id,
    paramId<z.infer<typeof conversationIdParam>>(req),
    query.before,
    query.limit,
  );
  res.json({ data, ...data });
});

export const postMessage = asyncHandler(async (req: Request, res: Response) => {
  const result = await sendMessage(
    requireUser(req).id,
    paramId<z.infer<typeof conversationIdParam>>(req),
    req.body as z.infer<typeof sendMessageSchema>,
  );
  res.json({ data: result, ...result });
});

export const readConversation = asyncHandler(async (req: Request, res: Response) => {
  const result = await markRead(
    requireUser(req).id,
    paramId<z.infer<typeof conversationIdParam>>(req),
  );
  res.json({ data: result, ...result });
});
