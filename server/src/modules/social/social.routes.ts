import { Router } from 'express';
import { validate } from '../../common/middleware/validate';
import {
  acceptRequest,
  add,
  conversations,
  declineRequest,
  friends,
  messages,
  postMessage,
  readConversation,
  remove,
  startConversation,
} from './social.controller';
import {
  addFriendSchema,
  conversationIdParam,
  createConversationSchema,
  friendIdParam,
  messagesQuery,
  requestIdParam,
  sendMessageSchema,
} from './social.schemas';

export const socialRoutes = Router();

socialRoutes.get('/friends', friends);
socialRoutes.post('/friends/requests', validate(addFriendSchema), add);
socialRoutes.post(
  '/friends/requests/:id/accept',
  validate(requestIdParam, 'params'),
  acceptRequest,
);
socialRoutes.post(
  '/friends/requests/:id/decline',
  validate(requestIdParam, 'params'),
  declineRequest,
);
socialRoutes.delete('/friends/:id', validate(friendIdParam, 'params'), remove);

socialRoutes.get('/conversations', conversations);
socialRoutes.post('/conversations', validate(createConversationSchema), startConversation);
socialRoutes.get(
  '/conversations/:id/messages',
  validate(conversationIdParam, 'params'),
  validate(messagesQuery, 'query'),
  messages,
);
socialRoutes.post(
  '/conversations/:id/messages',
  validate(conversationIdParam, 'params'),
  validate(sendMessageSchema),
  postMessage,
);
socialRoutes.post(
  '/conversations/:id/read',
  validate(conversationIdParam, 'params'),
  readConversation,
);
