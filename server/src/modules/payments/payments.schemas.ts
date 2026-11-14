import { z } from 'zod';

export const gatewayParams = z.object({
  gateway: z.enum(['esewa', 'khalti']),
});

export const paymentInitiateSchema = z
  .object({
    bookingId: z.coerce.bigint().positive(),
  })
  .strict();

export const paymentConfirmSchema = z
  .object({
    paymentId: z.coerce.bigint().positive(),
  })
  .strict();

export const checkoutParams = z.object({
  gateway: z.enum(['esewa', 'khalti']),
  paymentId: z.coerce.bigint().positive(),
});
