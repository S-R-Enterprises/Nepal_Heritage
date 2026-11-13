import { z } from 'zod';

export const routeListQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  q: z.string().trim().max(120).optional(),
  region: z.string().trim().max(80).optional(),
  difficulty: z.enum(['easy', 'moderate', 'hard']).optional(),
});

export const routeIdParams = z.object({
  id: z.coerce.bigint().positive(),
});
