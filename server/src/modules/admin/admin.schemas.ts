import { z } from 'zod';
import {
  GEM_CATEGORIES,
  GEM_NEPAL,
  GEM_SERVER_FLAGS,
} from '../gems/gems.schemas';
import { GEM_DECISIONS } from './admin.rules';

const idParams = z.object({
  id: z.coerce.bigint().positive(),
});

export const adminGemIdParams = idParams;
export const adminBookingIdParams = idParams;
export const adminPaymentIdParams = idParams;
export const adminUserIdParams = idParams;
export const adminHotelIdParams = idParams;
export const adminEventIdParams = idParams;
export const adminEventDayIdParams = idParams;
export const adminSiteIdParams = idParams;
export const adminRouteIdParams = idParams;

export const adminGemQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  // The guide uses pending_review; normalise it to the existing pending status.
  status: z
    .enum(['pending', 'pending_review', 'approved', 'rejected', 'needs_changes'])
    .default('pending')
    .transform((status) => (status === 'pending_review' ? 'pending' : status)),
  q: z.string().trim().max(120).optional(),
});

export const reviewGemSchema = z
  .object({
    decision: z.enum(GEM_DECISIONS),
    // Details are filled by the editor after looking at the photo. Existing
    // rows may already have them, so they stay optional in the request.
    name: z.string().trim().min(1).max(160).optional(),
    description: z.string().trim().max(4000).optional(),
    category: z.enum(GEM_CATEGORIES).optional(),
    latitude: z.coerce
      .number()
      .min(GEM_NEPAL.latMin)
      .max(GEM_NEPAL.latMax)
      .optional(),
    longitude: z.coerce
      .number()
      .min(GEM_NEPAL.lngMin)
      .max(GEM_NEPAL.lngMax)
      .optional(),
    isSacred: z.boolean().optional(),
    reviewNote: z.string().trim().max(500).optional(),
    // Editor can explicitly clear suspicion flags (required before XP on
    // mocked_location / near_duplicate gems).
    clearFlags: z.array(z.enum(GEM_SERVER_FLAGS)).max(GEM_SERVER_FLAGS.length).optional(),
    clearAllFlags: z.boolean().optional(),
  })
  .superRefine((value, ctx) => {
    if (
      (value.decision === 'rejected' || value.decision === 'needs_changes') &&
      !value.reviewNote
    ) {
      ctx.addIssue({
        code: 'custom',
        path: ['reviewNote'],
        message: 'Give the contributor a reason before rejecting or requesting changes.',
      });
    }
  });

export const adminBookingQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  q: z.string().trim().max(120).optional(),
  status: z.enum(['pending', 'paid', 'cancelled', 'expired', 'refunded']).optional(),
});

export const refundPaymentSchema = z.object({
  reason: z.string().trim().min(3).max(300),
});

export const refundBookingSchema = refundPaymentSchema;

export const adminUserQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  q: z.string().trim().max(120).optional(),
  role: z.enum(['traveler', 'operator', 'admin']).optional(),
});

export const assignRoleSchema = z.object({
  role: z.enum(['traveler', 'operator', 'admin']),
  siteIds: z.array(z.coerce.bigint().positive()).max(200).optional(),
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

export const adminSiteQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  q: z.string().trim().max(120).optional(),
});

const optionalText = (max: number) => z.string().trim().max(max).nullable().optional();
const latitude = z.coerce.number().min(-90).max(90);
const longitude = z.coerce.number().min(-180).max(180);
const dateOnly = z.coerce.date();
const timeOnly = z
  .string()
  .trim()
  .regex(/^([01]\d|2[0-3]):[0-5]\d(:[0-5]\d)?$/, 'Use HH:MM or HH:MM:SS');
const url = z.string().trim().url().max(500);

const sitePhotoSchema = z.object({
  url,
  sortOrder: z.coerce.number().int().min(0).max(100).optional(),
});

export const replaceSitePhotosSchema = z.object({
  photos: z.array(sitePhotoSchema).max(20),
});

const siteFields = {
  name: z.string().trim().min(3).max(160),
  nameNe: optionalText(160),
  description: z.string().trim().min(20).max(5000),
  descriptionNe: optionalText(5000),
  latitude,
  longitude,
  address: optionalText(255),
  heritageType: z.string().trim().min(2).max(40),
  unescoListed: z.boolean().optional(),
  active: z.boolean().optional(),
};

export const createSiteSchema = z.object({
  ...siteFields,
  photos: z.array(sitePhotoSchema).max(20).optional(),
});

export const updateSiteSchema = z
  .object({
    ...siteFields,
    name: siteFields.name.optional(),
    description: siteFields.description.optional(),
    latitude: latitude.optional(),
    longitude: longitude.optional(),
    heritageType: siteFields.heritageType.optional(),
    photos: z.array(sitePhotoSchema).max(20).optional(),
  })
  .refine((value) => Object.keys(value).length > 0, {
    message: 'Send at least one field to update.',
  });

const routeFields = {
  name: z.string().trim().min(3).max(160),
  nameNe: optionalText(160),
  region: z.string().trim().min(2).max(80),
  difficulty: z.enum(['easy', 'moderate', 'hard']),
  durationDays: z.coerce.number().int().positive().max(365),
  description: z.string().trim().min(20).max(5000),
  nearestSiteId: z.coerce.bigint().positive().nullable().optional(),
  active: z.boolean().optional(),
};

export const createRouteSchema = z.object(routeFields);

export const updateRouteSchema = z
  .object({
    ...routeFields,
    name: routeFields.name.optional(),
    region: routeFields.region.optional(),
    difficulty: routeFields.difficulty.optional(),
    durationDays: routeFields.durationDays.optional(),
    description: routeFields.description.optional(),
  })
  .refine((value) => Object.keys(value).length > 0, {
    message: 'Send at least one field to update.',
  });

const hotelFields = {
  siteId: z.coerce.bigint().positive(),
  name: z.string().trim().min(2).max(160),
  hotelType: z.enum([
    'star',
    'tourist_standard',
    'resort',
    'heritage_boutique',
    'lodge',
    'homestay',
  ]),
  starGrade: z.coerce.number().int().min(1).max(5).nullable().optional(),
  locallyOwned: z.boolean().optional(),
  sponsored: z.boolean().optional(),
  licenseVerified: z.boolean().optional(),
  contact: optionalText(120),
  url: url.nullable().optional(),
};

export const createHotelSchema = z.object(hotelFields);

export const updateHotelSchema = z
  .object({
    ...hotelFields,
    siteId: hotelFields.siteId.optional(),
    name: hotelFields.name.optional(),
    hotelType: hotelFields.hotelType.optional(),
  })
  .refine((value) => Object.keys(value).length > 0, {
    message: 'Send at least one field to update.',
  });

const eventFields = {
  name: z.string().trim().min(3).max(160),
  nameNe: optionalText(160),
  description: z.string().trim().min(20).max(5000),
  startDate: dateOnly,
  endDate: dateOnly,
  nepaliDateText: z.string().trim().min(2).max(80),
  city: z.string().trim().min(2).max(80),
  verifiedBy: optionalText(120),
  active: z.boolean().optional(),
};

const eventDayFields = {
  dayNumber: z.coerce.number().int().positive().max(60),
  date: dateOnly,
  title: z.string().trim().min(2).max(160),
  place: z.string().trim().min(2).max(160),
  latitude: latitude.nullable().optional(),
  longitude: longitude.nullable().optional(),
  startTime: timeOnly.nullable().optional(),
  notes: optionalText(5000),
};

export const createEventDaySchema = z.object({
  eventId: z.coerce.bigint().positive(),
  ...eventDayFields,
});

export const updateEventDaySchema = z
  .object({
    ...eventDayFields,
    dayNumber: eventDayFields.dayNumber.optional(),
    date: eventDayFields.date.optional(),
    title: eventDayFields.title.optional(),
    place: eventDayFields.place.optional(),
  })
  .refine((value) => Object.keys(value).length > 0, {
    message: 'Send at least one field to update.',
  });

export const createEventSchema = z
  .object({
    ...eventFields,
    days: z.array(z.object(eventDayFields)).max(60).optional(),
  })
  .refine((value) => value.startDate <= value.endDate, {
    message: 'endDate must be on or after startDate.',
    path: ['endDate'],
  });

export const updateEventSchema = z
  .object({
    ...eventFields,
    name: eventFields.name.optional(),
    description: eventFields.description.optional(),
    startDate: eventFields.startDate.optional(),
    endDate: eventFields.endDate.optional(),
    nepaliDateText: eventFields.nepaliDateText.optional(),
    city: eventFields.city.optional(),
  })
  .refine((value) => Object.keys(value).length > 0, {
    message: 'Send at least one field to update.',
  })
  .refine((value) => !value.startDate || !value.endDate || value.startDate <= value.endDate, {
    message: 'endDate must be on or after startDate.',
    path: ['endDate'],
  });

export const reconciliationQuery = z.object({
  date: z
    .string()
    .regex(/^\d{4}-\d{2}-\d{2}$/, 'Use YYYY-MM-DD')
    .optional(),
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
export type AdminSiteQueryInput = z.infer<typeof adminSiteQuery>;
export type ReplaceSitePhotosInput = z.infer<typeof replaceSitePhotosSchema>;
export type UpdateEventInput = z.infer<typeof updateEventSchema>;
export type CreateEventInput = z.infer<typeof createEventSchema>;
export type CreateEventDayInput = z.infer<typeof createEventDaySchema>;
export type UpdateEventDayInput = z.infer<typeof updateEventDaySchema>;
export type CreateSiteInput = z.infer<typeof createSiteSchema>;
export type UpdateSiteInput = z.infer<typeof updateSiteSchema>;
export type CreateRouteInput = z.infer<typeof createRouteSchema>;
export type UpdateRouteInput = z.infer<typeof updateRouteSchema>;
export type CreateHotelInput = z.infer<typeof createHotelSchema>;
export type UpdateHotelInput = z.infer<typeof updateHotelSchema>;
export type AdminAuditQueryInput = z.infer<typeof adminAuditQuery>;
