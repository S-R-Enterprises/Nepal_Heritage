import { z } from 'zod';

export const searchQuery = z.object({
  q: z.string().trim().min(1).max(120),
  type: z.enum(['all', 'site', 'route', 'event']).default('all'),
  limit: z.coerce.number().int().min(1).max(30).default(10),
});
