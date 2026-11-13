import { z } from 'zod';

export const siteListQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  q: z.string().trim().max(120).optional(),
  heritageType: z.string().trim().max(40).optional(),
  unescoListed: z
    .enum(['true', 'false'])
    .transform((value) => value === 'true')
    .optional(),
});

export const siteIdParams = z.object({
  id: z.coerce.bigint().positive(),
});
