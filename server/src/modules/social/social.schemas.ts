import { z } from 'zod';

export const friendIdParam = z.object({
  id: z.coerce.bigint().positive(),
});

export const requestIdParam = z.object({
  id: z.coerce.bigint().positive(),
});

export const conversationIdParam = z.object({
  id: z.coerce.bigint().positive(),
});

export const addFriendSchema = z
  .object({
    // A nickname or the email address of the traveller to add.
    handle: z.string().trim().min(2).max(255),
  })
  .strict();

/** Flutter sends `friendId`; `userId` is kept for older clients. */
export const createConversationSchema = z
  .object({
    friendId: z.coerce.bigint().positive().optional(),
    userId: z.coerce.bigint().positive().optional(),
  })
  .strict()
  .refine((value) => Boolean(value.friendId ?? value.userId), {
    message: 'Provide a friendId.',
    path: ['friendId'],
  });

export const messagesQuery = z.object({
  before: z.coerce.bigint().positive().optional(),
  limit: z.coerce.number().int().min(1).max(50).default(30),
});

export const sharePayloadSchema = z
  .object({
    type: z.enum(['site', 'trek', 'event', 'gem']),
    id: z.coerce.number().int().positive(),
    title: z.string().trim().min(1).max(200),
  })
  .strict();

export type SharePayload = z.infer<typeof sharePayloadSchema>;

export const sendMessageSchema = z
  .object({
    body: z.string().trim().max(4000).optional(),
    kind: z.string().trim().min(1).max(20).default('text'),
    payload: z.record(z.string(), z.unknown()).optional(),
  })
  .strict()
  .superRefine((value, ctx) => {
    if (value.kind === 'text' && !value.body?.trim()) {
      ctx.addIssue({
        code: 'custom',
        path: ['body'],
        message: 'A message needs text.',
      });
    }
    if (value.kind === 'share') {
      const result = sharePayloadSchema.safeParse(value.payload);
      if (!result.success) {
        ctx.addIssue({
          code: 'custom',
          path: ['payload'],
          message: 'A shared item needs type, id and title.',
        });
      }
    }
  })
  .transform((value) => ({
    ...value,
    body: value.body?.trim() ?? '',
    payload:
      value.kind === 'share'
        ? (sharePayloadSchema.parse(value.payload) as unknown as Record<string, unknown>)
        : (value.payload ?? {}),
  }));

export type SendMessageInput = z.infer<typeof sendMessageSchema>;
