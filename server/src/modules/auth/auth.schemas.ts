import { z } from 'zod';

export const syncSchema = z
  .object({
    name: z.string().trim().min(1).max(120).optional(),
    countryCode: z
      .string()
      .trim()
      .length(2, 'Use a two-letter country code')
      .transform((value) => value.toUpperCase()),
    phone: z.string().trim().max(20).nullable().optional(),
    language: z.enum(['en', 'ne']).optional(),
  })
  .strict();

export type SyncInput = z.infer<typeof syncSchema>;
