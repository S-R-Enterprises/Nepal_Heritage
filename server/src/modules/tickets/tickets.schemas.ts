import { z } from 'zod';

export const ticketIdParams = z.object({
  id: z.coerce.bigint().positive(),
});
