import { z } from 'zod';

const nickname = z
  .string()
  .trim()
  .min(2)
  .max(40)
  .regex(/^[\p{L}\p{N} ._-]+$/u, 'Use letters, numbers, spaces, dot, dash or underscore');

export const updateMeSchema = z
  .object({
    name: z.string().trim().min(1).max(120).optional(),
    phone: z.string().trim().max(20).nullable().optional(),
    countryCode: z
      .string()
      .trim()
      .length(2)
      .transform((value) => value.toUpperCase())
      .optional(),
    language: z.enum(['en', 'ne']).optional(),
    nickname: nickname.nullable().optional(),
    leaderboardOptIn: z.boolean().optional(),
  })
  .strict()
  .refine((value) => Object.keys(value).length > 0, {
    message: 'Provide at least one field to update',
  });

export const deviceTokenSchema = z
  .object({
    fcmToken: z.string().trim().min(20).max(255),
    platform: z.enum(['android', 'ios']),
  })
  .strict();
