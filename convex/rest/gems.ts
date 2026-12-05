import { badRequest, conflict, notFound, ok, created } from "../lib/errors";
import { requireUser } from "../lib/auth";
import { paginate, parsePagination } from "../lib/pagination";
import { iso, now } from "../lib/time";
import { nextId } from "../lib/ids";
import {
  asObject,
  assertKeys,
  optEnum,
  optIsoDateTime,
  optNumber,
  optString,
  reqEnum,
  reqNumber,
  reqString,
  reqArray,
} from "../lib/validate";
import type { GemDoc } from "../lib/documents";
import type { MutationCtx, QueryCtx } from "../_generated/server";
import type { MutationHandler, QueryHandler } from "./types";

const CATEGORIES = ["viewpoint", "temple", "eatery", "trail", "other"] as const;
const GEM_SOURCES = ["camera", "camera_adjusted", "manual"] as const;
const GEM_NEPAL = { latMin: 26.3, latMax: 30.5, lngMin: 80.0, lngMax: 88.3 } as const;
const DAY_MS = 86_400_000;

/* -------------------------------------------------------------------------- */
/* Mapping                                                                    */
/* -------------------------------------------------------------------------- */

function isSensitiveGem(gem: GemDoc): boolean {
  return Boolean(gem.isSacred || gem.flags?.includes("sacred_or_private"));
}

function publicCoordinate(value: number): number {
  return Math.round(value * 1000) / 1000;
}

interface MapGemOptions {
  /** Owners and admins may see photos that are still being processed. */
  includePendingPhotos?: boolean;
  /** Public responses round pins for gems flagged as sacred or private. */
  roundSensitiveCoordinates?: boolean;
}

export async function mapGem(
  ctx: QueryCtx | MutationCtx,
  gem: GemDoc,
  options: MapGemOptions = {},
) {
  const photos = await ctx.db
    .query("gemPhotos")
    .withIndex("by_gemId", (q) => q.eq("gemId", gem.id))
    .collect();
  const submitter = await ctx.db
    .query("users")
    .withIndex("by_legacyId", (q) => q.eq("id", gem.submittedBy))
    .unique();

  const sensitive = options.roundSensitiveCoordinates !== false && isSensitiveGem(gem);
  const visiblePhotos =
    options.includePendingPhotos === true
      ? photos
      : photos.filter((photo) => !photo.storageKey || photo.status === "ready");

  return {
    id: gem.id,
    name: gem.name,
    description: gem.description,
    category: gem.category,
    latitude: sensitive ? publicCoordinate(gem.latitude) : gem.latitude,
    longitude: sensitive ? publicCoordinate(gem.longitude) : gem.longitude,
    status: gem.status,
    reviewNote: gem.reviewNote,
    createdAt: iso(gem.createdAt),
    photos: visiblePhotos.map((photo) => ({ id: photo.id, url: photo.url })),
    submittedBy: submitter?.nickname ?? submitter?.name ?? "",
    // Additive fields for the offline sync/status chip.
    localUuid: gem.clientUuid ?? null,
    flags: gem.flags ?? [],
    publishedAt: iso(gem.publishedAt),
    // Extra detail is only exposed to owners and admins (see getGem).
    ...(options.includePendingPhotos
      ? {
          accuracyM: gem.accuracyM,
          capturedAt: iso(gem.capturedAt),
          receivedAt: iso(gem.receivedAt),
          isMocked: gem.isMocked,
          isSacred: gem.isSacred,
          municipality: gem.municipality,
          addressText: gem.addressText,
          originalLatitude: gem.originalLatitude,
          originalLongitude: gem.originalLongitude,
          duplicateOf: gem.duplicateOf,
          source: gem.source,
        }
      : {}),
  };
}

/* -------------------------------------------------------------------------- */
/* Flag helpers (ported from server/src/modules/gems/gems.service.ts)          */
/* -------------------------------------------------------------------------- */

function distanceMeters(aLat: number, aLng: number, bLat: number, bLng: number): number {
  const toRad = (value: number) => (value * Math.PI) / 180;
  const radius = 6_371_000;
  const dLat = toRad(bLat - aLat);
  const dLng = toRad(bLng - aLng);
  const h =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(aLat)) * Math.cos(toRad(bLat)) * Math.sin(dLng / 2) ** 2;
  return 2 * radius * Math.asin(Math.min(1, Math.sqrt(h)));
}

function distanceKm(aLat: number, aLng: number, bLat: number, bLng: number): number {
  return distanceMeters(aLat, aLng, bLat, bLng) / 1000;
}

interface GemFlagInput {
  latitude: number;
  longitude: number;
  originalLatitude: number;
  originalLongitude: number;
  accuracyM: number | null;
  capturedAt: number | null;
  isMocked: boolean;
  isSacred: boolean;
}

function computeGemFlags(input: GemFlagInput, nowMs: number): string[] {
  const flags: string[] = [];
  if (input.isMocked) flags.push("mocked_location");
  if (input.accuracyM !== null && input.accuracyM > 30) flags.push("low_accuracy");
  if (
    distanceMeters(
      input.latitude,
      input.longitude,
      input.originalLatitude,
      input.originalLongitude,
    ) > 500
  ) {
    flags.push("moved_pin_far");
  }
  if (input.capturedAt && nowMs - input.capturedAt > 3 * DAY_MS) flags.push("old_capture");
  if (input.isSacred) flags.push("sacred_or_private");
  return flags;
}

function assertCaptureTime(capturedAt: number | null, nowMs: number): void {
  if (!capturedAt || Number.isNaN(capturedAt)) {
    throw badRequest("BAD_TIME", "The capture time is not valid.");
  }
  const delta = nowMs - capturedAt;
  if (delta < -5 * 60_000 || delta > 30 * DAY_MS) {
    throw badRequest("BAD_TIME", "The capture time is not valid.");
  }
}

function assertGemPhotoKeys(userId: number, localUuid: string, keys: string[]): void {
  if (keys.length < 1 || keys.length > 3) {
    throw badRequest("BAD_PHOTO_KEY", "Send between 1 and 3 photos.");
  }
  const prefix = `gems/incoming/${userId}/${localUuid}/`;
  if (keys.some((key) => !key.startsWith(prefix))) {
    throw badRequest("BAD_PHOTO_KEY", "A photo key was not issued for this submission.");
  }
}

function isUuid(value: string): boolean {
  return /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(
    value,
  );
}

/* -------------------------------------------------------------------------- */
/* List / detail                                                              */
/* -------------------------------------------------------------------------- */

/** GET /gems — approved gems, optional category/search and nearby radius. */
export const listGems: QueryHandler = async ({ ctx, query }) => {
  const pagination = parsePagination(query);
  const category = optEnum(query.category, "category", CATEGORIES);
  const q = (query.q ?? "").trim().toLowerCase();
  const lat = optNumber(query.lat, "lat", -90, 90);
  const lng = optNumber(query.lng, "lng", -180, 180);
  const radiusKm = optNumber(query.radiusKm, "radiusKm", 1, 100) ?? 15;

  let gems = await ctx.db
    .query("gems")
    .withIndex("by_status_createdAt", (index) => index.eq("status", "approved"))
    .order("desc")
    .collect();

  if (category) gems = gems.filter((gem) => gem.category === category);
  if (q) {
    gems = gems.filter(
      (gem) =>
        gem.name.toLowerCase().includes(q) ||
        gem.description.toLowerCase().includes(q) ||
        (gem.municipality ?? "").toLowerCase().includes(q) ||
        (gem.addressText ?? "").toLowerCase().includes(q),
    );
  }

  if (lat !== undefined && lng !== undefined) {
    const candidates = gems.slice(0, 200);
    const withDistance = candidates
      .map((gem) => ({
        gem,
        distanceKm:
          Math.round(distanceKm(lat, lng, gem.latitude, gem.longitude) * 10) / 10,
      }))
      .filter((item) => item.distanceKm <= radiusKm)
      .sort((a, b) => a.distanceKm - b.distanceKm);

    const data = [];
    for (const item of withDistance.slice(
      pagination.skip,
      pagination.skip + pagination.take,
    )) {
      data.push({ ...(await mapGem(ctx, item.gem)), distanceKm: item.distanceKm });
    }
    return ok(paginate(data, { ...pagination, skip: 0 }, withDistance.length));
  }

  const data = [];
  for (const gem of gems.slice(pagination.skip, pagination.skip + pagination.take)) {
    data.push(await mapGem(ctx, gem));
  }
  return ok(paginate(data, { ...pagination, skip: 0 }, gems.length));
};

/** GET /gems/mine — compact status projection for offline reconciliation. */
export const myGems: QueryHandler = async ({ ctx, user }) => {
  const current = requireUser(user);
  const rows = await ctx.db
    .query("gems")
    .withIndex("by_submitter_createdAt", (q) => q.eq("submittedBy", current.id))
    .order("desc")
    .take(200);
  const items = rows.map((row) => ({
    id: row.id,
    localUuid: row.clientUuid,
    status: row.status,
    reviewNote: row.reviewNote,
    publishedAt: iso(row.publishedAt),
    flags: row.flags,
  }));
  return ok({ data: items, items });
};

/** GET /me/gems — the signed-in user's own gems, including pending photos. */
export const mySavedGems: QueryHandler = async ({ ctx, user }) => {
  const current = requireUser(user);
  const rows = await ctx.db
    .query("gems")
    .withIndex("by_submitter_createdAt", (q) => q.eq("submittedBy", current.id))
    .order("desc")
    .collect();
  const data = [];
  for (const gem of rows) {
    data.push(
      await mapGem(ctx, gem, {
        includePendingPhotos: true,
        roundSensitiveCoordinates: false,
      }),
    );
  }
  return ok({ data });
};

/** GET /gems/:id */
export const gemDetail: QueryHandler = async ({ ctx, user, params }) => {
  const current = requireUser(user);
  const id = Number(params.id);
  const gem = await ctx.db
    .query("gems")
    .withIndex("by_legacyId", (q) => q.eq("id", id))
    .unique();
  if (!gem) throw notFound("GEM_NOT_FOUND", "That hidden gem was not found.");

  const isPrivileged = gem.submittedBy === current.id || current.role === "admin";
  if (gem.status !== "approved" && !isPrivileged) {
    throw notFound("GEM_NOT_FOUND", "That hidden gem was not found.");
  }

  return ok({
    data: await mapGem(ctx, gem, {
      includePendingPhotos: isPrivileged,
      roundSensitiveCoordinates: !isPrivileged,
    }),
  });
};

/* -------------------------------------------------------------------------- */
/* Uploads                                                                    */
/* -------------------------------------------------------------------------- */

/**
 * POST /gems/uploads — the old S3 slot endpoint.
 *
 * Convex has no presigned PUT support, so the app uploads bytes to
 * `POST /api/v1/uploads` instead. The legacy response shape is preserved so
 * older clients fail gracefully instead of crashing on a missing `uploads` key.
 */
export const gemUploadSlot: MutationHandler = async ({ body }) => {
  const input = asObject(body);
  assertKeys(input, ["localUuid", "count", "contentType"]);
  const localUuid = reqString(input.localUuid, "localUuid", 1, 100);
  if (!isUuid(localUuid)) {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: [],
      fieldErrors: { localUuid: ["Invalid uuid"] },
    });
  }
  reqNumber(input.count, "count", 1, 3);
  reqEnum(input.contentType, "contentType", ["image/jpeg"] as const);
  return ok({
    data: { uploads: [] },
    uploads: [],
    note: "Upload directly to POST /api/v1/uploads instead.",
  });
};

/* -------------------------------------------------------------------------- */
/* Create / delete                                                            */
/* -------------------------------------------------------------------------- */

interface NormalizedGem {
  localUuid: string | null;
  name: string;
  description: string;
  category: (typeof CATEGORIES)[number];
  latitude: number;
  longitude: number;
  originalLatitude: number;
  originalLongitude: number;
  accuracyM: number | null;
  capturedAt: number | null;
  isMocked: boolean;
  isSacred: boolean;
  source: (typeof GEM_SOURCES)[number];
  photoKeys: string[];
  photoUrls: string[];
}

function normalizeGem(input: Record<string, unknown>): NormalizedGem {
  const rawUuid = input.localUuid;
  const localUuid =
    rawUuid === undefined || rawUuid === null
      ? null
      : reqString(rawUuid, "localUuid", 1, 100);
  if (localUuid && !isUuid(localUuid)) {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: [],
      fieldErrors: { localUuid: ["Invalid uuid"] },
    });
  }

  const source =
    optEnum(input.source, "source", GEM_SOURCES) ?? (localUuid ? "camera" : "manual");
  if (localUuid && source === "manual") {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: [],
      fieldErrors: { source: ["source cannot be manual when localUuid is set."] },
    });
  }

  const latitude = optNumber(input.latitude ?? input.lat, "latitude", -90, 90);
  const longitude = optNumber(input.longitude ?? input.lng, "longitude", -180, 180);
  if (latitude === undefined || longitude === undefined) {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: [],
      fieldErrors: { latitude: ["A latitude and longitude are required."] },
    });
  }

  const originalLatitude =
    optNumber(input.originalLatitude ?? input.originalLat, "originalLatitude", -90, 90) ??
    latitude;
  const originalLongitude =
    optNumber(input.originalLongitude ?? input.originalLng, "originalLongitude", -180, 180) ??
    longitude;

  const accuracyM = optNumber(input.accuracyM, "accuracyM", 0.001, 100) ?? null;
  const capturedAt = optIsoDateTime(input.capturedAt, "capturedAt") ?? null;
  const isMocked = input.isMocked === true;
  const isSacred = input.isSacred === true;

  const rawName = input.name ?? undefined;
  const rawDescription = input.description ?? input.note ?? undefined;
  const rawCategory = input.category ?? undefined;

  const name =
    rawName === null
      ? undefined
      : optString(rawName, "name", 1, 160);
  const description =
    rawDescription === null
      ? undefined
      : optString(rawDescription, "description", 1, 5000);
  const category =
    rawCategory === null
      ? undefined
      : optEnum(rawCategory, "category", CATEGORIES);

  const photoKeys =
    input.photoKeys === undefined
      ? []
      : reqArray(input.photoKeys, "photoKeys", 1, 3).map((key) =>
          reqString(key, "photoKeys", 1, 300),
        );
  const photoUrls =
    input.photos === undefined
      ? []
      : reqArray(input.photos, "photos", 0, 5).map((url) => {
          const value = reqString(url, "photos", 1, 2000);
          if (!/^https:\/\//i.test(value)) {
            throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
              formErrors: [],
              fieldErrors: { photos: ["Photo URLs must use HTTPS"] },
            });
          }
          return value;
        });

  const camera = Boolean(localUuid) || source === "camera" || source === "camera_adjusted";

  if (camera) {
    if (latitude < GEM_NEPAL.latMin || latitude > GEM_NEPAL.latMax) {
      throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
        formErrors: [],
        fieldErrors: { latitude: ["outside_nepal"] },
      });
    }
    if (longitude < GEM_NEPAL.lngMin || longitude > GEM_NEPAL.lngMax) {
      throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
        formErrors: [],
        fieldErrors: { longitude: ["outside_nepal"] },
      });
    }
    if (originalLatitude < GEM_NEPAL.latMin || originalLatitude > GEM_NEPAL.latMax) {
      throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
        formErrors: [],
        fieldErrors: { originalLatitude: ["outside_nepal"] },
      });
    }
    if (originalLongitude < GEM_NEPAL.lngMin || originalLongitude > GEM_NEPAL.lngMax) {
      throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
        formErrors: [],
        fieldErrors: { originalLongitude: ["outside_nepal"] },
      });
    }
    if (accuracyM === null) {
      throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
        formErrors: [],
        fieldErrors: { accuracyM: ["GPS accuracy is required."] },
      });
    }
    if (capturedAt === null) {
      throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
        formErrors: [],
        fieldErrors: { capturedAt: ["Capture time is required."] },
      });
    }
    if (!localUuid) {
      throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
        formErrors: [],
        fieldErrors: { localUuid: ["Camera submissions need a localUuid."] },
      });
    }
    if (photoKeys.length === 0 && photoUrls.length === 0) {
      throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
        formErrors: [],
        fieldErrors: { photoKeys: ["At least one photo key or photo URL is required."] },
      });
    }
  } else {
    // Preserve the legacy manual contract: name >= 3, description >= 20, category.
    if (!name || name.trim().length < 3) {
      throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
        formErrors: [],
        fieldErrors: { name: ["Use at least 3 characters."] },
      });
    }
    if (!description || description.trim().length < 20) {
      throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
        formErrors: [],
        fieldErrors: { description: ["Use at least 20 characters."] },
      });
    }
    if (!category) {
      throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
        formErrors: [],
        fieldErrors: { category: ["Choose a category."] },
      });
    }
  }

  return {
    localUuid,
    name: name?.trim() || "Hidden gem",
    description: (description ?? "").trim(),
    category: category ?? "other",
    latitude,
    longitude,
    originalLatitude,
    originalLongitude,
    accuracyM,
    capturedAt,
    isMocked,
    isSacred,
    source,
    photoKeys,
    photoUrls,
  };
}

async function insertGemPhotos(
  ctx: MutationCtx,
  gemId: number,
  createdAt: number,
  keys: string[],
  urls: string[],
) {
  for (const key of keys) {
    await ctx.db.insert("gemPhotos", {
      id: await nextId(ctx),
      gemId,
      // Incoming objects stay private. The legacy processor replaced this
      // marker with a public URL once the cleaned copy was ready.
      url: `private://${key}`,
      createdAt,
      storageKey: key,
      processedKey: null,
      status: "incoming",
      width: null,
      height: null,
      bytes: null,
      sha256: null,
      archivedKey: null,
      archivedAt: null,
    });
  }
  for (const url of urls) {
    await ctx.db.insert("gemPhotos", {
      id: await nextId(ctx),
      gemId,
      url,
      createdAt,
      storageKey: null,
      processedKey: null,
      status: "ready",
      width: null,
      height: null,
      bytes: null,
      sha256: null,
      archivedKey: null,
      archivedAt: null,
    });
  }
}

/** POST /gems — camera-first idempotent create and legacy manual create. */
export const createGem: MutationHandler = async ({ ctx, user, body, headers }) => {
  const current = requireUser(user);
  const input = asObject(body);
  assertKeys(input, [
    "localUuid",
    "name",
    "description",
    "note",
    "category",
    "latitude",
    "longitude",
    "lat",
    "lng",
    "originalLatitude",
    "originalLongitude",
    "originalLat",
    "originalLng",
    "accuracyM",
    "capturedAt",
    "isMocked",
    "isSacred",
    "source",
    "photoKeys",
    "photos",
  ]);

  const gem = normalizeGem(input);

  if (gem.localUuid) {
    const key = (headers["idempotency-key"] ?? "").trim();
    if (!key || key !== gem.localUuid) {
      throw badRequest(
        "IDEMPOTENCY_MISMATCH",
        "Idempotency-Key must equal localUuid.",
      );
    }

    const duplicate = await ctx.db
      .query("gems")
      .withIndex("by_submitter_clientUuid", (q) =>
        q.eq("submittedBy", current.id).eq("clientUuid", gem.localUuid),
      )
      .unique();
    if (duplicate) {
      const payload = { id: duplicate.id, status: duplicate.status };
      return {
        status: 409,
        body: { data: payload, ...payload },
      };
    }

    if (gem.source !== "manual") {
      assertCaptureTime(gem.capturedAt, now());
      if (gem.photoKeys.length) {
        assertGemPhotoKeys(current.id, gem.localUuid, gem.photoKeys);
      }
    }
  }

  const nowMs = now();
  const flags = computeGemFlags(
    {
      latitude: gem.latitude,
      longitude: gem.longitude,
      originalLatitude: gem.originalLatitude,
      originalLongitude: gem.originalLongitude,
      accuracyM: gem.accuracyM,
      capturedAt: gem.capturedAt,
      isMocked: gem.isMocked,
      isSacred: gem.isSacred,
    },
    nowMs,
  );

  const id = await nextId(ctx);
  await ctx.db.insert("gems", {
    id,
    submittedBy: current.id,
    clientUuid: gem.localUuid,
    name: gem.name,
    description: gem.description,
    category: gem.category,
    latitude: gem.latitude,
    longitude: gem.longitude,
    status: "pending",
    reviewNote: null,
    reviewedBy: null,
    reviewedAt: null,
    createdAt: nowMs,
    originalLatitude: gem.originalLatitude,
    originalLongitude: gem.originalLongitude,
    accuracyM: gem.accuracyM,
    capturedAt: gem.capturedAt,
    receivedAt: nowMs,
    isMocked: gem.isMocked,
    isSacred: gem.isSacred,
    source: gem.source,
    flags,
    duplicateOf: null,
    municipality: null,
    addressText: null,
    publishedAt: null,
  });

  await insertGemPhotos(ctx, id, nowMs, gem.photoKeys, gem.photoUrls);
  await ctx.db.insert("gemStatusEvents", {
    id: await nextId(ctx),
    gemId: id,
    fromStatus: null,
    toStatus: "pending",
    actorId: current.id,
    reason: null,
    createdAt: nowMs,
  });

  if (gem.localUuid) {
    // Top-level id/status are kept for clients generated from the guide;
    // data.id is the repository's existing envelope.
    const payload = { id, status: "pending" as const };
    return created({ data: payload, ...payload });
  }

  const saved = await ctx.db
    .query("gems")
    .withIndex("by_legacyId", (q) => q.eq("id", id))
    .unique();
  return created({
    data: saved
      ? await mapGem(ctx, saved, {
          includePendingPhotos: true,
          roundSensitiveCoordinates: false,
        })
      : { id, status: "pending" },
  });
};

/** DELETE /gems/:id — withdraw a gem that is still awaiting review. */
export const deleteGem: MutationHandler = async ({ ctx, user, params }) => {
  const current = requireUser(user);
  const id = Number(params.id);
  const gem = await ctx.db
    .query("gems")
    .withIndex("by_legacyId", (q) => q.eq("id", id))
    .unique();
  // A non-owner gets the same answer as a missing gem so ids cannot be probed.
  if (!gem || gem.submittedBy !== current.id) {
    throw notFound("GEM_NOT_FOUND", "That hidden gem was not found.");
  }
  if (gem.status !== "pending") {
    throw conflict(
      "GEM_NOT_DELETABLE",
      "This gem has already been reviewed and can no longer be withdrawn.",
    );
  }

  const photos = await ctx.db
    .query("gemPhotos")
    .withIndex("by_gemId", (q) => q.eq("gemId", id))
    .collect();
  for (const photo of photos) await ctx.db.delete(photo._id);

  const events = await ctx.db
    .query("gemStatusEvents")
    .withIndex("by_gem_createdAt", (q) => q.eq("gemId", id))
    .collect();
  for (const event of events) await ctx.db.delete(event._id);

  await ctx.db.delete(gem._id);
  return ok({ data: { id }, id });
};
