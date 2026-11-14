import { z } from 'zod';

const bookingItem = z
  .object({
    ticketTypeId: z.coerce.bigint().positive(),
    quantity: z.number().int().min(1).max(10),
  })
  .strict();

export const createBookingSchema = z
  .object({
    visitDate: z
      .string()
      .regex(/^\d{4}-\d{2}-\d{2}$/, 'Use YYYY-MM-DD for the visit date.'),
    items: z.array(bookingItem).min(1).max(4),
  })
  .strict()
  .superRefine((value, ctx) => {
    const seen = new Set<string>();
    for (const item of value.items) {
      const key = item.ticketTypeId.toString();
      if (seen.has(key)) {
        ctx.addIssue({
          code: z.ZodIssueCode.custom,
          path: ['items'],
          message: 'Each ticket type may appear only once.',
        });
      }
      seen.add(key);
    }
  });

export const bookingIdParams = z.object({
  id: z.coerce.bigint().positive(),
});

export const bookingListQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
});
