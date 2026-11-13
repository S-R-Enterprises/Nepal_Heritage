import { z } from 'zod';

export const gemListQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  q: z.string().trim().max(120).optional(),
  category: z.enum(['viewpoint', 'temple', 'eatery', 'trail', 'other']).optional(),
  lat: z.coerce.number().min(-90).max(90).optional(),
  lng: z.coerce.number().min(-180).max(180).optional(),
  radiusKm: z.coerce.number().min(1).max(100).default(15),
});

export const gemIdParams = z.object({
  id: z.coerce.bigint().positive(),
});

const httpsUrl = z
  .string()
  .url()
  .refine((value) => value.startsWith('https://'), 'Photo URLs must use HTTPS');

export const createGemSchema = z
  .object({
    name: z.string().trim().min(3).max(160),
    description: z.string().trim().min(20).max(5000),
    category: z.enum(['viewpoint', 'temple', 'eatery', 'trail', 'other']),
    latitude: z.number().min(-90).max(90),
    longitude: z.number().min(-180).max(180),
    photos: z.array(httpsUrl).max(5).default([]),
  })
  .strict();
