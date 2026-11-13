import { z } from 'zod';
import { GEM_DECISIONS } from './admin.rules';

export const adminGemIdParams = z.object({
  id: z.coerce.bigint().positive(),
});

export const adminBookingIdParams = z.object({
  id: z.coerce.bigint().positive(),
});

export const adminUserIdParams = z.object({
  id: z.coerce.bigint().positive(),
});

export const adminHotelIdParams = z.object({
  id: z.coerce.bigint().positive(),
});

export const adminEventIdParams = z.object({
  id: z.coerce.bigint().positive(),
});

export const adminGemQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  status: z.enum(['pending', 'approved', 'rejected', 'needs_changes']).default('pending'),
  q: z.string().trim().max(120).optional(),
});

export const reviewGemSchema = z.object({
  decision: z.enum(GEM_DECISIONS),
  reviewNote: z.string().trim().max(500).optional(),
});

export const adminBookingQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  q: z.string().trim().max(120).optional(),
  status: z
    .enum(['pending', 'paid', 'cancelled', 'expired', 'refunded'])
    .optional(),
});

export const refundBookingSchema = z.object({
  reason: z.string().trim().min(3).max(300),
});

export const adminUserQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  q: z.string().trim().max(120).optional(),
  role: z.enum(['traveler', 'operator', 'admin']).optional(),
});

export const assignRoleSchema = z.object({
  role: z.enum(['traveler', 'operator', 'admin']),
});

export const adminHotelQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  q: z.string().trim().max(120).optional(),
  verified: z
    .union([z.boolean(), z.enum(['true', 'false'])])
    .transform((value) => value === true || value === 'true')
    .optional(),
});

export const verifyHotelSchema = z.object({
  verified: z.boolean(),
});

export const adminEventQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  q: z.string().trim().max(120).optional(),
});

export const updateEventSchema = z
  .object({
    name: z.string().trim().min(3).max(160).optional(),
    nameNe: z.string().trim().max(160).nullable().optional(),
    description: z.string().trim().min(20).max(5000).optional(),
    nepaliDateText: z.string().trim().min(2).max(80).optional(),
    city: z.string().trim().min(2).max(80).optional(),
    verifiedBy: z.string().trim().max(120).nullable().optional(),
    active: z.boolean().optional(),
  })
  .refine((value) => Object.keys(value).length > 0, {
    message: 'Send at least one field to update.',
  });

export const adminAuditQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  action: z.string().trim().max(60).optional(),
  targetType: z.string().trim().max(40).optional(),
});

export type ReviewGemInput = z.infer<typeof reviewGemSchema>;
export type AdminBookingQueryInput = z.infer<typeof adminBookingQuery>;
export type AdminUserQueryInput = z.infer<typeof adminUserQuery>;
export type AssignRoleInput = z.infer<typeof assignRoleSchema>;
export type AdminHotelQueryInput = z.infer<typeof adminHotelQuery>;
export type AdminEventQueryInput = z.infer<typeof adminEventQuery>;
export type UpdateEventInput = z.infer<typeof updateEventSchema>;
export type AdminAuditQueryInput = z.infer<typeof adminAuditQuery>;
