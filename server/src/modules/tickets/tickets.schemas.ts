import { z } from 'zod';

export const ticketIdParams = z.object({
  id: z.coerce.bigint().positive(),
});

export const scanTicketSchema = z.object({
  /** Raw QR contents, which may be the signed NH1 wrapper. */
  qrToken: z.string().trim().min(8).max(512),
});
