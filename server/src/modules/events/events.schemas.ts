import { z } from 'zod';

export const eventListQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  q: z.string().trim().max(120).optional(),
  when: z.enum(['upcoming', 'now', 'past', 'all']).default('all'),
  city: z.string().trim().max(80).optional(),
});

export const eventIdParams = z.object({
  id: z.coerce.bigint().positive(),
});
