import { internalMutation, internalQuery } from "../_generated/server";
import { apiArgs } from "../lib/args";
import {
  fail,
  isRecord,
  ok,
  paged,
  raw,
  readBoolean,
  readNumber,
  readString,
  readStringArray,
  validationError,
} from "../lib/api";
import {
  displayName,
  requireRole,
  requireUser,
  type Ctx,
} from "../lib/auth";
import { parsePagination } from "../lib/constants";
import { nextId } from "../lib/ids";
import { iso } from "../lib/time";
import type { Doc } from "../_generated/dataModel";

const NEPAL = { minLat: 26.3, maxLat: 30.5, minLng: 80.0, maxLng: 88.3 };
const DAY_MS = 86_400_000;

function haversineKm(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number,
): number {
  const toRad = (value: number) => (value * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) ** 2;
  return 6371 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function roundCoord(value: number): number {
  return Math.round(value * 1000) / 1000;
}

function isSensitive(gem: Doc<"gems">): boolean {
  return gem.isSacred || gem.flags.includes("sacred_or_private");
}

async function photosFor(ctx: Ctx, gemId: number) {
  const photos = await ctx.db
    .query("gemPhotos")
    .withIndex("by_gem", (q) => q.eq("gemId", gemId))
    .collect();
  photos.sort((a, b) => a.id - b.id);
  return photos;
}

async function submitterName(ctx: Ctx, userId: number): Promise<string> {
  const user = await ctx.db
    .query("users")
    .withIndex("by_numeric_id", (q) => q.eq("id", userId))
    .unique();
  return user ? displayName(user) : "Traveller";
}

export async function gemView(
  ctx: Ctx,
  gem: Doc<"gems">,
  options: { includeUnready: boolean; distanceKm?: number },
) {
  const allPhotos = await photosFor(ctx, gem.id);
  const photos = options.includeUnready
    ? allPhotos
    : allPhotos.filter((photo) => photo.status === "ready");
  const sensitive = isSensitive(gem);
  const view: Record<string, unknown> = {
    id: gem.id,
    name: gem.name,
    description: gem.description,
    category: gem.category,
    latitude: sensitive && !options.includeUnready
      ? roundCoord(gem.latitude)
      : gem.latitude,
    longitude: sensitive && !options.includeUnready
      ? roundCoord(gem.longitude)
      : gem.longitude,
    status: gem.status,
    reviewNote: gem.reviewNote ?? null,
    createdAt: iso(gem.createdAt),
    photos: photos.map((photo) => ({ id: photo.id, url: photo.url })),
    submittedBy: await submitterName(ctx, gem.submittedBy),
    localUuid: gem.clientUuid ?? null,
    flags: gem.flags,
    publishedAt: iso(gem.publishedAt),
  };
  if (options.distanceKm !== undefined) {
    view.distanceKm = Math.round(options.distanceKm * 10) / 10;
  }
  return view;
}

export const list = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const pagination = parsePagination(query);
    const q = readString(query.q)?.trim().toLowerCase();
    const category = readString(query.category);
    const lat = readNumber(query.lat);
    const lng = readNumber(query.lng);
    const radiusRaw = readNumber(query.radiusKm);
    const radiusKm = radiusRaw && radiusRaw >= 1 ? Math.min(radiusRaw, 100) : 15;
    const hasLocation =
      lat !== undefined &&
      lng !== undefined &&
      lat >= -90 &&
      lat <= 90 &&
      lng >= -180 &&
      lng <= 180;

    let rows = await ctx.db
      .query("gems")
      .withIndex("by_status_created", (idx) => idx.eq("status", "approved"))
      .collect();
    rows = rows.filter((gem) => {
      if (category && gem.category !== category) return false;
      if (q) {
        const haystack = `${gem.name} ${gem.description}`.toLowerCase();
        if (!haystack.includes(q)) return false;
      }
      if (hasLocation) {
        const distance = haversineKm(lat!, lng!, gem.latitude, gem.longitude);
        if (distance > radiusKm) return false;
      }
      return true;
    });
    rows.sort((a, b) => b.createdAt - a.createdAt);

    if (hasLocation) {
      const withDistance = rows
        .map((gem) => ({
          gem,
          distanceKm: haversineKm(lat!, lng!, gem.latitude, gem.longitude),
        }))
        .sort((a, b) => a.distanceKm - b.distanceKm);
      rows = withDistance.map((row) => row.gem);
      const total = rows.length;
      const page = withDistance.slice(
        pagination.skip,
        pagination.skip + pagination.take,
      );
      return paged(
        await Promise.all(
          page.map((row) =>
            gemView(ctx, row.gem, {
              includeUnready: false,
              distanceKm: row.distanceKm,
            }),
          ),
        ),
        pagination.page,
        pagination.pageSize,
        total,
      );
    }

    const total = rows.length;
    const page = rows.slice(pagination.skip, pagination.skip + pagination.take);
    return paged(
      await Promise.all(
        page.map((gem) => gemView(ctx, gem, { includeUnready: false })),
      ),
      pagination.page,
      pagination.pageSize,
      total,
    );
  },
});

export const detail = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const id = Number((isRecord(args.query) ? args.query.id : undefined) ?? 0);
    const gem = await ctx.db
      .query("gems")
      .withIndex("by_numeric_id", (q) => q.eq("id", id))
      .unique();
    if (!gem) return fail(404, "GEM_NOT_FOUND", "That hidden gem was not found.");
    const privileged =
      auth.user.role === "admin" || gem.submittedBy === auth.user.id;
    if (gem.status !== "approved" && !privileged) {
      return fail(404, "GEM_NOT_FOUND", "That hidden gem was not found.");
    }
    return ok(await gemView(ctx, gem, { includeUnready: privileged }));
  },
});

export const mine = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const rows = await ctx.db
      .query("gems")
      .withIndex("by_submitted", (q) => q.eq("submittedBy", auth.user.id))
      .collect();
    rows.sort((a, b) => b.createdAt - a.createdAt);
    const items = rows.slice(0, 200).map((gem) => ({
      id: gem.id,
      localUuid: gem.clientUuid ?? null,
      status: gem.status,
      reviewNote: gem.reviewNote ?? null,
      publishedAt: iso(gem.publishedAt),
      flags: gem.flags,
    }));
    return raw({ data: items, items });
  },
});

export const myGems = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const rows = await ctx.db
      .query("gems")
      .withIndex("by_submitted", (q) => q.eq("submittedBy", auth.user.id))
      .collect();
    rows.sort((a, b) => b.createdAt - a.createdAt);
    return ok(
      await Promise.all(
        rows.map((gem) => gemView(ctx, gem, { includeUnready: true })),
      ),
    );
  },
});

function computeFlags(input: {
  isMocked: boolean;
  isSacred: boolean;
  accuracyM?: number;
  capturedAt?: number;
  latitude: number;
  longitude: number;
  originalLatitude?: number;
  originalLongitude?: number;
}): string[] {
  const flags: string[] = [];
  if (input.isMocked) flags.push("mocked_location");
  if (input.accuracyM !== undefined && input.accuracyM > 100) {
    flags.push("low_accuracy");
  }
  if (
    input.originalLatitude !== undefined &&
    input.originalLongitude !== undefined &&
    haversineKm(
      input.originalLatitude,
      input.originalLongitude,
      input.latitude,
      input.longitude,
    ) > 0.5
  ) {
    flags.push("moved_pin_far");
  }
  if (input.capturedAt !== undefined && Date.now() - input.capturedAt > 30 * DAY_MS) {
    flags.push("old_capture");
  }
  if (input.isSacred) flags.push("sacred_or_private");
  return flags;
}

function parseIso(value: unknown): number | undefined {
  if (typeof value !== "string") return undefined;
  const ms = Date.parse(value);
  return Number.isFinite(ms) ? ms : undefined;
}

export const create = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const user = auth.user;
    const input = isRecord(args.body) ? args.body : {};
    const localUuid = readString(input.localUuid);

    const latitude =
      readNumber(input.latitude) ?? readNumber(input.lat);
    const longitude =
      readNumber(input.longitude) ?? readNumber(input.lng);
    if (latitude === undefined || longitude === undefined) {
      return validationError("A location is required.", {
        latitude: ["A location is required."],
      });
    }
    if (
      latitude < NEPAL.minLat ||
      latitude > NEPAL.maxLat ||
      longitude < NEPAL.minLng ||
      longitude > NEPAL.maxLng
    ) {
      return fail(
        400,
        "VALIDATION_ERROR",
        "Camera submissions must be inside Nepal.",
        { fieldErrors: { latitude: ["outside_nepal"] }, formErrors: [] },
      );
    }

    const photoUrls = readStringArray(input.photos) ?? [];
    const photoKeys = readStringArray(input.photoKeys) ?? [];
    if (photoUrls.length > 5) {
      return validationError("Use up to five photos.");
    }
    for (const url of photoUrls) {
      if (!/^https:\/\//i.test(url)) {
        return validationError("Photo URLs must use HTTPS.");
      }
    }

    const isMocked = readBoolean(input.isMocked) ?? false;
    const isSacred = readBoolean(input.isSacred) ?? false;
    const accuracyM = readNumber(input.accuracyM);
    const capturedAt = parseIso(input.capturedAt);
    const originalLatitude =
      readNumber(input.originalLatitude) ?? readNumber(input.originalLat);
    const originalLongitude =
      readNumber(input.originalLongitude) ?? readNumber(input.originalLng);
    const note = readString(input.description) ?? readString(input.note);
    const category = readString(input.category);

    if (localUuid) {
      if (args.idempotencyKey !== localUuid) {
        return fail(
          400,
          "IDEMPOTENCY_MISMATCH",
          "The Idempotency-Key must match localUuid.",
        );
      }
      if (
        accuracyM === undefined ||
        capturedAt === undefined ||
        (photoUrls.length === 0 && photoKeys.length === 0)
      ) {
        return validationError(
          "Camera submissions need accuracy, capture time and a photo.",
        );
      }
      if (
        capturedAt > Date.now() + 5 * 60_000 ||
        capturedAt < Date.now() - 30 * DAY_MS
      ) {
        return fail(400, "BAD_TIME", "The capture time is not valid.");
      }
      for (const key of photoKeys) {
        if (!key.startsWith(`gems/incoming/${user.id}/${localUuid}/`)) {
          return fail(400, "BAD_PHOTO_KEY", "That photo key is not valid.");
        }
      }
      const existing = await ctx.db
        .query("gems")
        .withIndex("by_client_uuid", (q) =>
          q.eq("submittedBy", user.id).eq("clientUuid", localUuid),
        )
        .unique();
      if (existing) {
        return raw(
          { data: { id: existing.id, status: existing.status }, id: existing.id, status: existing.status },
          409,
        );
      }

      const id = await nextId(ctx, "gems");
      const now = Date.now();
      const flags = computeFlags({
        isMocked,
        isSacred,
        accuracyM,
        capturedAt,
        latitude,
        longitude,
        originalLatitude,
        originalLongitude,
      });
      await ctx.db.insert("gems", {
        id,
        submittedBy: user.id,
        clientUuid: localUuid,
        name: readString(input.name)?.trim() || "Hidden gem",
        description: (note ?? "").slice(0, 5000),
        category:
          category === "viewpoint" ||
          category === "temple" ||
          category === "eatery" ||
          category === "trail" ||
          category === "other"
            ? category
            : "other",
        latitude,
        longitude,
        status: "pending",
        createdAt: now,
        originalLatitude,
        originalLongitude,
        accuracyM,
        capturedAt,
        receivedAt: now,
        isMocked,
        isSacred,
        source: readString(input.source) === "camera_adjusted"
          ? "camera_adjusted"
          : "camera",
        flags,
      });
      for (const url of photoUrls) {
        await ctx.db.insert("gemPhotos", {
          id: await nextId(ctx, "gemPhotos"),
          gemId: id,
          url,
          status: "ready",
          createdAt: now,
        });
      }
      // Legacy clients may still send S3 keys. Keep them private until an
      // editor can process them, mirroring the old `incoming` status.
      for (const key of photoKeys) {
        await ctx.db.insert("gemPhotos", {
          id: await nextId(ctx, "gemPhotos"),
          gemId: id,
          url: `private://${key}`,
          storageKey: key,
          status: "incoming",
          createdAt: now,
        });
      }
      return raw({ data: { id, status: "pending" }, id, status: "pending" }, 201);
    }

    // Legacy manual submission.
    const name = readString(input.name)?.trim();
    const description = (note ?? "").trim();
    if (!name || name.length < 3) {
      return validationError("Give the gem a name.");
    }
    if (description.length < 20) {
      return validationError("Describe the gem in at least 20 characters.");
    }
    if (
      category !== "viewpoint" &&
      category !== "temple" &&
      category !== "eatery" &&
      category !== "trail" &&
      category !== "other"
    ) {
      return validationError("Choose a category.");
    }

    const id = await nextId(ctx, "gems");
    const now = Date.now();
    const flags = computeFlags({
      isMocked,
      isSacred,
      accuracyM,
      capturedAt,
      latitude,
      longitude,
      originalLatitude,
      originalLongitude,
    });
    await ctx.db.insert("gems", {
      id,
      submittedBy: user.id,
      name,
      description,
      category,
      latitude,
      longitude,
      status: "pending",
      createdAt: now,
      receivedAt: now,
      isMocked,
      isSacred,
      source: "manual",
      flags,
    });
    for (const url of photoUrls) {
      await ctx.db.insert("gemPhotos", {
        id: await nextId(ctx, "gemPhotos"),
        gemId: id,
        url,
        status: "ready",
        createdAt: now,
      });
    }
    const gem = (await ctx.db
      .query("gems")
      .withIndex("by_numeric_id", (q) => q.eq("id", id))
      .unique())!;
    return ok(await gemView(ctx, gem, { includeUnready: true }), 201);
  },
});

export const remove = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const id = Number((isRecord(args.query) ? args.query.id : undefined) ?? 0);
    const gem = await ctx.db
      .query("gems")
      .withIndex("by_numeric_id", (q) => q.eq("id", id))
      .unique();
    if (!gem || gem.submittedBy !== auth.user.id) {
      return fail(404, "GEM_NOT_FOUND", "That hidden gem was not found.");
    }
    if (gem.status !== "pending") {
      return fail(
        409,
        "GEM_NOT_DELETABLE",
        "Only a gem that is still pending can be deleted.",
      );
    }
    const photos = await ctx.db
      .query("gemPhotos")
      .withIndex("by_gem", (q) => q.eq("gemId", gem.id))
      .collect();
    for (const photo of photos) await ctx.db.delete(photo._id);
    const events = await ctx.db
      .query("gemStatusEvents")
      .withIndex("by_gem", (q) => q.eq("gemId", gem.id))
      .collect();
    for (const event of events) await ctx.db.delete(event._id);
    await ctx.db.delete(gem._id);
    return raw({ data: { id }, id });
  },
});

export const uploads = internalMutation({
  args: apiArgs,
  handler: async () => {
    return fail(
      503,
      "STORAGE_NOT_CONFIGURED",
      "Photos upload through the Convex upload endpoint on this deployment.",
    );
  },
});

export { photosFor };
