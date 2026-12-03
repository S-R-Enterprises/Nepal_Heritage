import { z } from 'zod';

export const GEM_NEPAL = { latMin: 26.3, latMax: 30.5, lngMin: 80.0, lngMax: 88.3 } as const;

export const GEM_CATEGORIES = ['viewpoint', 'temple', 'eatery', 'trail', 'other'] as const;
export const GEM_SOURCES = ['camera', 'camera_adjusted', 'manual'] as const;
export const GEM_SERVER_FLAGS = [
  'mocked_location',
  'low_accuracy',
  'moved_pin_far',
  'old_capture',
  'sacred_or_private',
  'near_duplicate',
] as const;

export const gemListQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  q: z.string().trim().max(120).optional(),
  category: z.enum(GEM_CATEGORIES).optional(),
  lat: z.coerce.number().min(-90).max(90).optional(),
  lng: z.coerce.number().min(-180).max(180).optional(),
  radiusKm: z.coerce.number().min(1).max(100).default(15),
});

export const gemIdParams = z.object({
  id: z.coerce.bigint().positive(),
});

const httpsUrl = z
  .string()
  .url()
  .refine((value) => value.startsWith('https://'), 'Photo URLs must use HTTPS');

const latitude = z.number().min(-90).max(90);
const longitude = z.number().min(-180).max(180);

/** POST /gems/uploads: 1-3 private JPEG slots for one local UUID. */
export const gemUploadsSchema = z
  .object({
    localUuid: z.string().uuid(),
    count: z.number().int().min(1).max(3),
    contentType: z.literal('image/jpeg'),
  })
  .strict();

/**
 * Accepts both the camera-first payload and the legacy manual form so old
 * clients keep working. Unknown fields are rejected.
 */
export const createGemSchema = z
  .object({
    localUuid: z.string().uuid().optional(),
    name: z.string().trim().min(1).max(160).nullish(),
    description: z.string().trim().max(5000).nullish(),
    // The camera flow calls the optional text "note"; it is the description.
    note: z.string().trim().max(5000).optional(),
    category: z.enum(GEM_CATEGORIES).nullish(),
    latitude: latitude.optional(),
    longitude: longitude.optional(),
    // Guide/Flutter short names.
    lat: latitude.optional(),
    lng: longitude.optional(),
    originalLatitude: latitude.optional(),
    originalLongitude: longitude.optional(),
    originalLat: latitude.optional(),
    originalLng: longitude.optional(),
    accuracyM: z.number().positive().max(100).optional(),
    capturedAt: z.string().datetime().optional(),
    isMocked: z.boolean().optional(),
    isSacred: z.boolean().optional(),
    source: z.enum(GEM_SOURCES).optional(),
    photoKeys: z.array(z.string().trim().min(1).max(300)).min(1).max(3).optional(),
    photos: z.array(httpsUrl).max(5).optional(),
  })
  .strict()
  .superRefine((value, ctx) => {
    // A localUuid always means the camera-first flow. An explicit "manual"
    // source is only valid for legacy submissions without a localUuid.
    if (value.localUuid && value.source === 'manual') {
      ctx.addIssue({
        code: 'custom',
        path: ['source'],
        message: 'source cannot be manual when localUuid is set.',
      });
    }
    const isCamera =
      Boolean(value.localUuid) || value.source === 'camera' || value.source === 'camera_adjusted';
    const finalLat = value.latitude ?? value.lat;
    const finalLng = value.longitude ?? value.lng;

    if (finalLat === undefined || finalLng === undefined) {
      ctx.addIssue({
        code: 'custom',
        path: ['latitude'],
        message: 'A latitude and longitude are required.',
      });
      return;
    }

    // Legacy manual submissions keep their previous, worldwide bounds.
    if (isCamera) {
      if (finalLat < GEM_NEPAL.latMin || finalLat > GEM_NEPAL.latMax) {
        ctx.addIssue({ code: 'custom', path: ['latitude'], message: 'outside_nepal' });
      }
      if (finalLng < GEM_NEPAL.lngMin || finalLng > GEM_NEPAL.lngMax) {
        ctx.addIssue({ code: 'custom', path: ['longitude'], message: 'outside_nepal' });
      }
      const originalLat = value.originalLatitude ?? value.originalLat;
      const originalLng = value.originalLongitude ?? value.originalLng;
      if (
        originalLat !== undefined &&
        (originalLat < GEM_NEPAL.latMin || originalLat > GEM_NEPAL.latMax)
      ) {
        ctx.addIssue({ code: 'custom', path: ['originalLatitude'], message: 'outside_nepal' });
      }
      if (
        originalLng !== undefined &&
        (originalLng < GEM_NEPAL.lngMin || originalLng > GEM_NEPAL.lngMax)
      ) {
        ctx.addIssue({ code: 'custom', path: ['originalLongitude'], message: 'outside_nepal' });
      }
      if (value.accuracyM === undefined) {
        ctx.addIssue({ code: 'custom', path: ['accuracyM'], message: 'GPS accuracy is required.' });
      }
      if (!value.capturedAt) {
        ctx.addIssue({
          code: 'custom',
          path: ['capturedAt'],
          message: 'Capture time is required.',
        });
      }
      if (!value.localUuid) {
        ctx.addIssue({
          code: 'custom',
          path: ['localUuid'],
          message: 'Camera submissions need a localUuid.',
        });
      }
      if (!value.photoKeys?.length && !value.photos?.length) {
        ctx.addIssue({
          code: 'custom',
          path: ['photoKeys'],
          message: 'At least one photo key or photo URL is required.',
        });
      }
    }

    if (!value.localUuid) {
      // Preserve the legacy contract: name >= 3, description >= 20, category.
      if (!value.name || value.name.trim().length < 3) {
        ctx.addIssue({ code: 'custom', path: ['name'], message: 'Use at least 3 characters.' });
      }
      const description = value.description ?? value.note;
      if (!description || description.trim().length < 20) {
        ctx.addIssue({
          code: 'custom',
          path: ['description'],
          message: 'Use at least 20 characters.',
        });
      }
      if (!value.category) {
        ctx.addIssue({ code: 'custom', path: ['category'], message: 'Choose a category.' });
      }
    }
  });

export type CreateGemInput = z.infer<typeof createGemSchema>;
export type GemUploadsInput = z.infer<typeof gemUploadsSchema>;

/** Normalises short/long field names once, before validation or persistence. */
export function resolvedGemFields(input: CreateGemInput) {
  return {
    name: input.name?.trim() || 'Hidden gem',
    description: (input.description ?? input.note ?? '').trim(),
    category: input.category ?? ('other' as const),
    latitude: (input.latitude ?? input.lat)!,
    longitude: (input.longitude ?? input.lng)!,
    originalLatitude: input.originalLatitude ?? input.originalLat ?? (input.latitude ?? input.lat)!,
    originalLongitude:
      input.originalLongitude ?? input.originalLng ?? (input.longitude ?? input.lng)!,
    accuracyM: input.accuracyM ?? null,
    capturedAt: input.capturedAt ? new Date(input.capturedAt) : null,
    isMocked: input.isMocked ?? false,
    isSacred: input.isSacred ?? false,
    source: input.source ?? (input.localUuid ? 'camera' : 'manual'),
    photoKeys: input.photoKeys ?? [],
    legacyPhotos: input.photos ?? [],
  };
}
