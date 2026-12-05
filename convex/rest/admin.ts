/**
 * Admin REST handlers.
 *
 * This ports `server/src/modules/admin/*` onto the Convex data model. The
 * original service used Prisma transactions, includes and `bigint` ids. Here
 * foreign keys are the legacy numeric ids stored on each document, relations
 * are loaded with extra index queries, and every write in a handler runs in
 * the implicit Convex mutation transaction.
 *
 * Simplifications compared with Express:
 *   - Prisma `$transaction` blocks become the surrounding mutation.
 *   - Incoming gem photos are never re-signed; Convex stores a permanent URL.
 *   - XP badge grants are not replayed here (the xp module owns them); the gem
 *     award still records the ledger row and moves totalXp/levelNo.
 *   - Containment filters (`contains`) are implemented in JS.
 */

import { badRequest, conflict, notFound, ok } from "../lib/errors";
import { requireRole } from "../lib/auth";
import { writeAudit } from "../lib/audit";
import { nextId } from "../lib/ids";
import { iso, now, startOfUtcDay } from "../lib/time";
import { paginate, parsePagination } from "../lib/pagination";
import { DAILY_XP_CAP, XP_VALUES } from "../lib/constants";
import {
  asObject,
  assertKeys,
  isoDateTime,
  optBoolean,
  optEnum,
  optInt,
  optNumber,
  optString,
  qString,
  reqArray,
  reqBoolean,
  reqEnum,
  reqInt,
  reqString,
  requireParam,
} from "../lib/validate";
import type { Doc } from "../_generated/dataModel";
import type { MutationCtx, QueryCtx } from "../_generated/server";
import type { MutationHandler, QueryHandler } from "./types";

type DbCtx = QueryCtx | MutationCtx;

const GEM_DECISIONS = ["approved", "rejected", "needs_changes"] as const;
type GemDecision = (typeof GEM_DECISIONS)[number];

const GEM_STATUSES = ["pending", "approved", "rejected", "needs_changes"] as const;

const GEM_CATEGORIES = ["viewpoint", "temple", "eatery", "trail", "other"] as const;

const GEM_SERVER_FLAGS = [
  "mocked_location",
  "low_accuracy",
  "moved_pin_far",
  "old_capture",
  "sacred_or_private",
  "near_duplicate",
] as const;

const XP_BLOCKING_FLAGS = ["mocked_location", "near_duplicate"] as const;

const BOOKING_STATUSES = ["pending", "paid", "cancelled", "expired", "refunded"] as const;

const USER_ROLES = ["traveler", "operator", "admin"] as const;
type UserRole = (typeof USER_ROLES)[number];

function fieldError(field: string, message: string) {
  return badRequest("VALIDATION_ERROR", "Check the request and try again.", {
    formErrors: [],
    fieldErrors: { [field]: [message] },
  });
}

/** Haversine distance in metres, matching `gems.service.ts`. */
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

/** Flags left after an editor explicitly clears some of them. */
function unclearedFlags(flags: string[], clearedFlags: string[] = []): string[] {
  return flags.filter((flag) => !clearedFlags.includes(flag));
}

/** Only a first approval earns XP, and never while a fraud flag remains. */
function awardsGemXp(
  previousStatus: string,
  decision: GemDecision,
  flags: string[] = [],
  clearedFlags: string[] = [],
): boolean {
  if (decision !== "approved" || previousStatus === "approved") return false;
  const remaining = unclearedFlags(flags, clearedFlags);
  return !remaining.some((flag) => (XP_BLOCKING_FLAGS as readonly string[]).includes(flag));
}

/** The last admin cannot demote themselves or anyone else. */
function blocksLastAdmin(targetRole: string, newRole: string, adminCount: number): boolean {
  return targetRole === "admin" && newRole !== "admin" && adminCount <= 1;
}

function parseNumericId(value: string | undefined): number | null {
  if (!value || !/^\d+$/.test(value)) return null;
  const id = Number(value);
  return Number.isSafeInteger(id) ? id : null;
}

// ---------------------------------------------------------------------------
// Projections
// ---------------------------------------------------------------------------

async function mapAdminGem(ctx: DbCtx, gem: Doc<"gems">) {
  const photos = await ctx.db
    .query("gemPhotos")
    .withIndex("by_gemId", (q) => q.eq("gemId", gem.id))
    .collect();
  const submitter = await ctx.db
    .query("users")
    .withIndex("by_legacyId", (q) => q.eq("id", gem.submittedBy))
    .unique();

  const originalLatitude = gem.originalLatitude;
  const originalLongitude = gem.originalLongitude;
  const hasOriginal = originalLatitude !== null && originalLongitude !== null;
  const pinMovedM = hasOriginal
    ? Math.round(distanceMeters(originalLatitude, originalLongitude, gem.latitude, gem.longitude))
    : null;

  return {
    id: gem.id,
    name: gem.name,
    description: gem.description,
    category: gem.category,
    latitude: gem.latitude,
    longitude: gem.longitude,
    status: gem.status,
    reviewNote: gem.reviewNote,
    reviewedAt: iso(gem.reviewedAt),
    createdAt: iso(gem.createdAt),
    // Convex stores uploads behind a stable URL, so no signed GET is needed.
    photos: photos.map((photo) => ({
      id: photo.id,
      url: photo.url,
      storageKey: photo.storageKey,
      processedKey: photo.processedKey,
      status: photo.status,
    })),
    submittedBy: submitter ? (submitter.nickname ?? submitter.name) : "",
    submitterEmail: submitter?.email ?? null,
    // Capture evidence for the editor queue.
    localUuid: gem.clientUuid,
    source: gem.source,
    accuracyM: gem.accuracyM,
    capturedAt: iso(gem.capturedAt),
    receivedAt: iso(gem.receivedAt),
    isMocked: gem.isMocked,
    isSacred: gem.isSacred,
    flags: gem.flags,
    originalLatitude: hasOriginal ? originalLatitude : null,
    originalLongitude: hasOriginal ? originalLongitude : null,
    pinMovedM,
    publishedAt: iso(gem.publishedAt),
  };
}

export async function mapAdminBooking(ctx: DbCtx, booking: Doc<"bookings">) {
  const user = await ctx.db
    .query("users")
    .withIndex("by_legacyId", (q) => q.eq("id", booking.userId))
    .unique();

  const items = await ctx.db
    .query("bookingItems")
    .withIndex("by_bookingId", (q) => q.eq("bookingId", booking.id))
    .collect();

  const sites: string[] = [];
  let ticketCount = 0;
  let usedTickets = 0;
  for (const item of items) {
    const ticketType = await ctx.db
      .query("ticketTypes")
      .withIndex("by_legacyId", (q) => q.eq("id", item.ticketTypeId))
      .unique();
    const site = ticketType
      ? await ctx.db
          .query("sites")
          .withIndex("by_legacyId", (q) => q.eq("id", ticketType.siteId))
          .unique()
      : null;
    if (site) sites.push(site.name);

    const tickets = await ctx.db
      .query("tickets")
      .withIndex("by_bookingItemId", (q) => q.eq("bookingItemId", item.id))
      .collect();
    ticketCount += tickets.length;
    usedTickets += tickets.filter((ticket) => ticket.status === "used").length;
  }

  const payments = await ctx.db
    .query("payments")
    .withIndex("by_booking_createdAt", (q) => q.eq("bookingId", booking.id))
    .collect();
  payments.sort((a, b) => b.createdAt - a.createdAt);

  return {
    id: booking.id,
    status: booking.status,
    visitDate: iso(booking.visitDate),
    totalNpr: booking.totalNpr,
    createdAt: iso(booking.createdAt),
    holdExpiresAt: iso(booking.holdExpiresAt),
    idempotencyKey: booking.idempotencyKey,
    user: {
      id: booking.userId,
      name: user?.name ?? "",
      email: user?.email ?? "",
      nickname: user?.nickname ?? null,
    },
    sites,
    ticketCount,
    usedTickets,
    payments: payments.map((payment) => ({
      id: payment.id,
      gateway: payment.gateway,
      status: payment.status,
      amountNpr: payment.amountNpr,
      createdAt: iso(payment.createdAt),
    })),
  };
}

function mapAdminUser(user: Doc<"users">) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    nickname: user.nickname,
    countryCode: user.countryCode,
    role: user.role,
    totalXp: user.totalXp,
    levelNo: user.levelNo,
    createdAt: iso(user.createdAt),
    deleted: Boolean(user.deletedAt),
  };
}

function mapAdminHotel(hotel: Doc<"hotels">, site: Doc<"sites"> | null) {
  return {
    id: hotel.id,
    name: hotel.name,
    hotelType: hotel.hotelType,
    starGrade: hotel.starGrade,
    locallyOwned: hotel.locallyOwned,
    sponsored: hotel.sponsored,
    licenseVerified: hotel.licenseVerified,
    contact: hotel.contact,
    url: hotel.url,
    siteId: hotel.siteId,
    siteName: site?.name ?? "",
  };
}

function mapAdminEvent(event: Doc<"events">, days: Array<Doc<"eventDays">>) {
  return {
    id: event.id,
    name: event.name,
    nameNe: event.nameNe,
    description: event.description,
    startDate: iso(event.startDate),
    endDate: iso(event.endDate),
    nepaliDateText: event.nepaliDateText,
    city: event.city,
    verifiedBy: event.verifiedBy,
    verifiedAt: iso(event.verifiedAt),
    active: event.active,
    days: days.map((day) => ({
      id: day.id,
      dayNumber: day.dayNumber,
      date: iso(day.date),
      title: day.title,
      place: day.place,
      latitude: day.latitude,
      longitude: day.longitude,
      startTime: iso(day.startTime),
      notes: day.notes,
    })),
  };
}

async function mapAdminSite(ctx: DbCtx, site: Doc<"sites">) {
  const photos = await ctx.db
    .query("sitePhotos")
    .withIndex("by_site_sort", (q) => q.eq("siteId", site.id))
    .collect();
  photos.sort((a, b) => a.sortOrder - b.sortOrder);
  return {
    id: site.id,
    name: site.name,
    nameNe: site.nameNe,
    description: site.description,
    descriptionNe: site.descriptionNe,
    latitude: site.latitude,
    longitude: site.longitude,
    address: site.address,
    heritageType: site.heritageType,
    unescoListed: site.unescoListed,
    active: site.active,
    createdAt: iso(site.createdAt),
    photos: photos.map((photo) => ({
      id: photo.id,
      siteId: photo.siteId,
      url: photo.url,
      sortOrder: photo.sortOrder,
      createdAt: iso(photo.createdAt),
    })),
  };
}

// ---------------------------------------------------------------------------
// Gem XP award (a small, transaction-local version of progress/xp.service.ts)
// ---------------------------------------------------------------------------

interface GemAwardOutcome {
  awarded: boolean;
  capped: boolean;
  points: number;
  totalXp: number;
  levelNo: number;
  levelUp: { levelNo: number; name: string } | null;
  badges: Array<{ code: string; name: string }>;
}

async function awardGemXp(
  ctx: MutationCtx,
  userId: number,
  sourceId: number,
): Promise<GemAwardOutcome | null> {
  const user = await ctx.db
    .query("users")
    .withIndex("by_legacyId", (q) => q.eq("id", userId))
    .unique();
  if (!user) return null;

  const existing = await ctx.db
    .query("xpEvents")
    .withIndex("by_user_type_sourceId", (q) =>
      q.eq("userId", userId).eq("type", "gem_approved").eq("sourceId", sourceId),
    )
    .unique();

  if (existing) {
    return {
      awarded: false,
      capped: false,
      points: existing.points,
      totalXp: user.totalXp,
      levelNo: user.levelNo,
      levelUp: null,
      badges: [],
    };
  }

  const dayStart = startOfUtcDay();
  const ledger = await ctx.db
    .query("xpEvents")
    .withIndex("by_user_createdAt", (q) => q.eq("userId", userId))
    .collect();
  const usedToday = ledger
    .filter((event) => event.createdAt >= dayStart)
    .reduce((sum, event) => sum + event.points, 0);

  const points = XP_VALUES.gem_approved;
  const grant = Math.min(points, Math.max(0, DAILY_XP_CAP - usedToday));
  if (grant <= 0) {
    return {
      awarded: false,
      capped: true,
      points: 0,
      totalXp: user.totalXp,
      levelNo: user.levelNo,
      levelUp: null,
      badges: [],
    };
  }

  await ctx.db.insert("xpEvents", {
    id: await nextId(ctx),
    userId,
    type: "gem_approved",
    sourceId,
    points: grant,
    createdAt: now(),
  });

  const totalXp = user.totalXp + grant;
  const levels = await ctx.db.query("levels").collect();
  let levelNo = 1;
  for (const level of levels) {
    if (totalXp >= level.xpRequired && level.levelNo > levelNo) levelNo = level.levelNo;
  }
  const levelRow = levels.find((level) => level.levelNo === levelNo);
  const levelUp =
    levelNo !== user.levelNo && levelRow
      ? { levelNo: levelRow.levelNo, name: levelRow.name }
      : null;

  await ctx.db.patch(user._id, { totalXp, levelNo });

  return {
    awarded: true,
    capped: grant < points,
    points: grant,
    totalXp,
    levelNo,
    levelUp,
    // Badge evaluation lives in the progress module; keep the response shape.
    badges: [],
  };
}

// ---------------------------------------------------------------------------
// Dashboard
// ---------------------------------------------------------------------------

/** GET /admin/summary */
export const adminSummary: QueryHandler = async ({ ctx, user }) => {
  requireRole(user, "admin");

  const today = startOfUtcDay();
  const pendingGems = await ctx.db
    .query("gems")
    .withIndex("by_status_createdAt", (q) => q.eq("status", "pending"))
    .collect();
  const bookings = await ctx.db.query("bookings").collect();

  const bookingsToday = bookings.filter((booking) => booking.createdAt >= today);
  const revenueTodayNpr = bookingsToday
    .filter((booking) => booking.status === "paid")
    .reduce((sum, booking) => sum + booking.totalNpr, 0);
  const refunds = bookings.filter((booking) => booking.status === "refunded").length;

  const operators = await ctx.db
    .query("users")
    .withIndex("by_role", (q) => q.eq("role", "operator"))
    .collect();

  return ok({
    data: {
      pendingGems: pendingGems.length,
      bookingsToday: bookingsToday.length,
      revenueTodayNpr,
      operators: operators.filter((row) => !row.deletedAt).length,
      refunds,
    },
  });
};

// ---------------------------------------------------------------------------
// Gems
// ---------------------------------------------------------------------------

/** GET /admin/gems */
export const adminGems: QueryHandler = async ({ ctx, user, query }) => {
  requireRole(user, "admin");

  const pagination = parsePagination(query);
  const rawStatus = qString(query.status) ?? "pending";
  const normalizedStatus = rawStatus === "pending_review" ? "pending" : rawStatus;
  const status = reqEnum(normalizedStatus, "status", GEM_STATUSES);
  const needle = qString(query.q)?.toLowerCase();

  let rows = await ctx.db
    .query("gems")
    .withIndex("by_status_receivedAt", (q) => q.eq("status", status))
    .collect();

  if (needle) {
    rows = rows.filter(
      (gem) =>
        gem.name.toLowerCase().includes(needle) ||
        gem.description.toLowerCase().includes(needle),
    );
  }

  // Careful-review items (sacred/private) go first, then oldest first.
  rows.sort((a, b) => {
    const aSacred = a.flags.includes("sacred_or_private") ? 1 : 0;
    const bSacred = b.flags.includes("sacred_or_private") ? 1 : 0;
    return (
      bSacred - aSacred ||
      a.receivedAt - b.receivedAt ||
      (a.id < b.id ? -1 : a.id > b.id ? 1 : 0)
    );
  });

  const page = rows.slice(pagination.skip, pagination.skip + pagination.take);
  const data = [];
  for (const gem of page) data.push(await mapAdminGem(ctx, gem));
  return ok(paginate(data, { ...pagination, skip: 0 }, rows.length));
};

/** PATCH /admin/gems/:id */
export const reviewGem: MutationHandler = async ({ ctx, user, params, body }) => {
  const admin = requireRole(user, "admin");
  const gemId = requireParam(params, "id");

  const input = asObject(body);
  assertKeys(input, [
    "decision",
    "name",
    "description",
    "category",
    "latitude",
    "longitude",
    "isSacred",
    "reviewNote",
    "clearFlags",
    "clearAllFlags",
  ]);

  const decision = reqEnum(input.decision, "decision", GEM_DECISIONS);
  const name = optString(input.name, "name", 1, 160);
  const description = optString(input.description, "description", 0, 4000);
  const category = optEnum(input.category, "category", GEM_CATEGORIES);
  const latitude = optNumber(input.latitude, "latitude", 26.3, 30.5);
  const longitude = optNumber(input.longitude, "longitude", 80.0, 88.3);
  const isSacred = optBoolean(input.isSacred, "isSacred");
  const reviewNote = optString(input.reviewNote, "reviewNote", 1, 500);
  const clearAllFlags = optBoolean(input.clearAllFlags, "clearAllFlags");

  let clearFlags: string[] | undefined;
  if (input.clearFlags !== undefined) {
    clearFlags = reqArray(input.clearFlags, "clearFlags", 0, GEM_SERVER_FLAGS.length).map(
      (flag) => reqEnum(flag, "clearFlags", GEM_SERVER_FLAGS),
    );
  }

  if ((decision === "rejected" || decision === "needs_changes") && !reviewNote) {
    throw fieldError(
      "reviewNote",
      "Give the contributor a reason before rejecting or requesting changes.",
    );
  }

  const existing = await ctx.db
    .query("gems")
    .withIndex("by_legacyId", (q) => q.eq("id", gemId))
    .unique();
  if (!existing) throw notFound("GEM_NOT_FOUND", "That hidden gem was not found.");

  // A camera gem must have a cleaned public copy before it can go live.
  const photos = await ctx.db
    .query("gemPhotos")
    .withIndex("by_gemId", (q) => q.eq("gemId", gemId))
    .collect();
  const unprocessedCameraPhotos = photos.some(
    (photo) => photo.storageKey !== null && photo.status !== "ready",
  );
  if (decision === "approved" && unprocessedCameraPhotos) {
    throw conflict(
      "PHOTOS_NOT_READY",
      "Wait for the photos to finish processing before publishing this gem.",
    );
  }

  const clearedFlags = clearAllFlags ? [...existing.flags] : (clearFlags ?? []);
  const remainingFlags = unclearedFlags(existing.flags, clearedFlags);

  const finalLatitude = latitude ?? existing.latitude;
  const finalLongitude = longitude ?? existing.longitude;
  const finalName = name ?? existing.name;
  const finalCategory = category ?? existing.category;
  if (decision === "approved" && (!finalName || !finalCategory)) {
    throw badRequest(
      "GEM_DETAILS_REQUIRED",
      "Add a place name and category before publishing this gem.",
    );
  }

  const originalLatitude = existing.originalLatitude;
  const originalLongitude = existing.originalLongitude;
  const hasOriginal = originalLatitude !== null && originalLongitude !== null;
  const pinMovedFar =
    hasOriginal &&
    distanceMeters(originalLatitude, originalLongitude, finalLatitude, finalLongitude) > 500;

  const finalFlags = [...remainingFlags];
  if (pinMovedFar && !finalFlags.includes("moved_pin_far")) finalFlags.push("moved_pin_far");
  if (isSacred === true && !finalFlags.includes("sacred_or_private")) {
    finalFlags.push("sacred_or_private");
  }
  if (isSacred === false) {
    const index = finalFlags.indexOf("sacred_or_private");
    if (index >= 0) finalFlags.splice(index, 1);
  }

  const canAward = awardsGemXp(existing.status, decision, existing.flags, clearedFlags);
  const reviewedAt = now();

  const patch: Partial<Doc<"gems">> = {
    name: finalName,
    description: description ?? existing.description,
    category: finalCategory,
    latitude: finalLatitude,
    longitude: finalLongitude,
    isSacred: isSacred ?? existing.isSacred,
    source: pinMovedFar ? "camera_adjusted" : existing.source,
    status: decision,
    reviewNote: reviewNote ?? null,
    reviewedBy: admin.id,
    reviewedAt,
    flags: finalFlags,
    publishedAt: decision === "approved" ? (existing.publishedAt ?? reviewedAt) : null,
  };
  await ctx.db.patch(existing._id, patch);

  const xp = canAward
    ? await awardGemXp(ctx, existing.submittedBy, existing.id)
    : null;

  await ctx.db.insert("gemStatusEvents", {
    id: await nextId(ctx),
    gemId: existing.id,
    fromStatus: existing.status,
    toStatus: decision,
    actorId: admin.id,
    reason: reviewNote ?? null,
    createdAt: now(),
  });

  const xpSuppressed = !canAward && decision === "approved";
  await writeAudit(ctx, {
    actorId: admin.id,
    action: "admin.gem.review",
    targetType: "gem",
    targetId: existing.id,
    details: {
      decision,
      previousStatus: existing.status,
      reviewNote: reviewNote ?? null,
      clearedFlags,
      remainingFlags: finalFlags,
      pinMovedFar,
      xpAwarded: xp?.points ?? 0,
      xpSuppressed,
    },
  });

  const updated = await ctx.db.get(existing._id);
  if (!updated) throw new Error("Gem update failed");

  return ok({
    data: {
      gem: await mapAdminGem(ctx, updated),
      xp,
      flags: finalFlags,
      xpSuppressed,
    },
  });
};

// ---------------------------------------------------------------------------
// Bookings
// ---------------------------------------------------------------------------

/** GET /admin/bookings */
export const adminBookings: QueryHandler = async ({ ctx, user, query }) => {
  requireRole(user, "admin");

  const pagination = parsePagination(query);
  const rawStatus = qString(query.status);
  const status = rawStatus === undefined ? undefined : reqEnum(rawStatus, "status", BOOKING_STATUSES);
  const q = qString(query.q);
  const needle = q?.toLowerCase();
  const numericId = parseNumericId(q);

  const all = await ctx.db.query("bookings").collect();
  const matched: Array<Doc<"bookings">> = [];

  for (const booking of all) {
    if (status && booking.status !== status) continue;
    if (q) {
      const bookingUser = await ctx.db
        .query("users")
        .withIndex("by_legacyId", (idx) => idx.eq("id", booking.userId))
        .unique();
      const hit =
        (numericId !== null && booking.id === numericId) ||
        (booking.idempotencyKey ?? "").includes(q) ||
        (bookingUser?.email ?? "").toLowerCase().includes(needle ?? "") ||
        (bookingUser?.name ?? "").toLowerCase().includes(needle ?? "") ||
        (bookingUser?.nickname ?? "").toLowerCase().includes(needle ?? "");
      if (!hit) continue;
    }
    matched.push(booking);
  }

  matched.sort((a, b) => b.createdAt - a.createdAt);

  const page = matched.slice(pagination.skip, pagination.skip + pagination.take);
  const data = [];
  for (const booking of page) data.push(await mapAdminBooking(ctx, booking));
  return ok(paginate(data, { ...pagination, skip: 0 }, matched.length));
};

// ---------------------------------------------------------------------------
// Users
// ---------------------------------------------------------------------------

/** GET /admin/users */
export const adminUsers: QueryHandler = async ({ ctx, user, query }) => {
  requireRole(user, "admin");

  const pagination = parsePagination(query);
  const rawRole = qString(query.role);
  const role = rawRole === undefined ? undefined : reqEnum(rawRole, "role", USER_ROLES);
  const needle = qString(query.q)?.toLowerCase();

  let rows = await ctx.db.query("users").collect();

  if (role) rows = rows.filter((row) => row.role === role);
  if (needle) {
    rows = rows.filter(
      (row) =>
        row.name.toLowerCase().includes(needle) ||
        row.email.toLowerCase().includes(needle) ||
        (row.nickname ?? "").toLowerCase().includes(needle),
    );
  }

  rows.sort((a, b) => b.createdAt - a.createdAt);

  const page = rows.slice(pagination.skip, pagination.skip + pagination.take);
  return ok(paginate(page.map(mapAdminUser), { ...pagination, skip: 0 }, rows.length));
};

/** PATCH /admin/users/:id/role */
export const assignUserRole: MutationHandler = async ({ ctx, user, params, body }) => {
  const admin = requireRole(user, "admin");
  const userId = requireParam(params, "id");

  const input = asObject(body);
  assertKeys(input, ["role", "siteIds"]);

  const role = reqEnum(input.role, "role", USER_ROLES) as UserRole;
  let siteIds: number[] | undefined;
  if (input.siteIds !== undefined) {
    siteIds = reqArray(input.siteIds, "siteIds", 0, 200).map((value, index) =>
      reqInt(value, `siteIds.${index}`, 1),
    );
  }

  if (admin.id === userId) {
    throw conflict("CANNOT_CHANGE_OWN_ROLE", "You cannot change your own role.");
  }

  const target = await ctx.db
    .query("users")
    .withIndex("by_legacyId", (q) => q.eq("id", userId))
    .unique();
  if (!target) throw notFound("USER_NOT_FOUND", "That user was not found.");

  const assignedSiteIds = role === "operator" ? siteIds : undefined;
  if (assignedSiteIds && assignedSiteIds.length > 0) {
    for (const siteId of assignedSiteIds) {
      const site = await ctx.db
        .query("sites")
        .withIndex("by_legacyId", (q) => q.eq("id", siteId))
        .unique();
      if (!site) {
        throw notFound("SITE_NOT_FOUND", "One of those heritage sites was not found.");
      }
    }
  }

  if (target.role === role && assignedSiteIds === undefined) return ok({ data: mapAdminUser(target) });

  if (target.role === "admin" && role !== "admin") {
    const admins = await ctx.db
      .query("users")
      .withIndex("by_role", (q) => q.eq("role", "admin"))
      .collect();
    const adminCount = admins.filter((row) => !row.deletedAt).length;
    if (blocksLastAdmin(target.role, role, adminCount)) {
      throw conflict("LAST_ADMIN", "At least one admin must remain.");
    }
  }

  await ctx.db.patch(target._id, { role });

  // An operator manages exactly the sites assigned here. An admin can manage
  // every site, and a traveler manages none.
  if (role === "operator" && assignedSiteIds !== undefined) {
    const links = await ctx.db
      .query("operatorSites")
      .withIndex("by_userId", (q) => q.eq("userId", userId))
      .collect();
    for (const link of links) await ctx.db.delete(link._id);
    for (const siteId of assignedSiteIds) {
      await ctx.db.insert("operatorSites", {
        id: await nextId(ctx),
        userId,
        siteId,
        createdAt: now(),
      });
    }
  } else if (role !== "operator") {
    const links = await ctx.db
      .query("operatorSites")
      .withIndex("by_userId", (q) => q.eq("userId", userId))
      .collect();
    for (const link of links) await ctx.db.delete(link._id);
  }

  await writeAudit(ctx, {
    actorId: admin.id,
    action: "admin.user.role",
    targetType: "user",
    targetId: userId,
    details: {
      from: target.role,
      to: role,
      assignedSiteIds: assignedSiteIds?.map((id) => id.toString()) ?? null,
    },
  });

  const updated = (await ctx.db.get(target._id)) ?? target;
  return ok({ data: mapAdminUser(updated) });
};

// ---------------------------------------------------------------------------
// Hotels
// ---------------------------------------------------------------------------

/** GET /admin/hotels */
export const adminHotels: QueryHandler = async ({ ctx, user, query }) => {
  requireRole(user, "admin");

  const pagination = parsePagination(query);
  const rawVerified = qString(query.verified);
  let verified: boolean | undefined;
  if (rawVerified !== undefined) {
    if (rawVerified === "true") verified = true;
    else if (rawVerified === "false") verified = false;
    else throw fieldError("verified", "Use true or false.");
  }
  const needle = qString(query.q)?.toLowerCase();

  const sites = await ctx.db.query("sites").collect();
  const siteById = new Map<number, Doc<"sites">>();
  for (const site of sites) siteById.set(site.id, site);

  let rows = await ctx.db.query("hotels").collect();
  if (verified !== undefined) rows = rows.filter((hotel) => hotel.licenseVerified === verified);
  if (needle) {
    rows = rows.filter((hotel) => {
      const site = siteById.get(hotel.siteId);
      return (
        hotel.name.toLowerCase().includes(needle) ||
        (site?.name ?? "").toLowerCase().includes(needle)
      );
    });
  }

  rows.sort(
    (a, b) =>
      Number(a.licenseVerified) - Number(b.licenseVerified) || a.name.localeCompare(b.name),
  );

  const page = rows.slice(pagination.skip, pagination.skip + pagination.take);
  return ok(
    paginate(
      page.map((hotel) => mapAdminHotel(hotel, siteById.get(hotel.siteId) ?? null)),
      { ...pagination, skip: 0 },
      rows.length,
    ),
  );
};

/** PATCH /admin/hotels/:id/verify */
export const verifyHotel: MutationHandler = async ({ ctx, user, params, body }) => {
  const admin = requireRole(user, "admin");
  const hotelId = requireParam(params, "id");

  const input = asObject(body);
  assertKeys(input, ["verified"]);
  const verified = reqBoolean(input.verified, "verified");

  const existing = await ctx.db
    .query("hotels")
    .withIndex("by_legacyId", (q) => q.eq("id", hotelId))
    .unique();
  if (!existing) throw notFound("HOTEL_NOT_FOUND", "That hotel was not found.");

  await ctx.db.patch(existing._id, { licenseVerified: verified });

  await writeAudit(ctx, {
    actorId: admin.id,
    action: "admin.hotel.verify",
    targetType: "hotel",
    targetId: hotelId,
    details: { verified, previous: existing.licenseVerified },
  });

  const updated = (await ctx.db.get(existing._id)) ?? existing;
  const site = await ctx.db
    .query("sites")
    .withIndex("by_legacyId", (q) => q.eq("id", updated.siteId))
    .unique();
  return ok({ data: mapAdminHotel(updated, site) });
};

// ---------------------------------------------------------------------------
// Sites
// ---------------------------------------------------------------------------

/** GET /admin/sites */
export const adminSites: QueryHandler = async ({ ctx, user, query }) => {
  requireRole(user, "admin");

  const pagination = parsePagination(query);
  const needle = qString(query.q)?.toLowerCase();

  let rows = await ctx.db.query("sites").collect();
  if (needle) {
    rows = rows.filter(
      (site) =>
        site.name.toLowerCase().includes(needle) ||
        (site.nameNe ?? "").toLowerCase().includes(needle),
    );
  }
  rows.sort((a, b) => a.name.localeCompare(b.name));

  const page = rows.slice(pagination.skip, pagination.skip + pagination.take);
  const data = [];
  for (const site of page) {
    const photos = await ctx.db
      .query("sitePhotos")
      .withIndex("by_site_sort", (q) => q.eq("siteId", site.id))
      .collect();
    photos.sort((a, b) => a.sortOrder - b.sortOrder);
    data.push({
      id: site.id,
      name: site.name,
      nameNe: site.nameNe,
      heritageType: site.heritageType,
      active: site.active,
      photos: photos.map((photo) => ({
        id: photo.id,
        url: photo.url,
        sortOrder: photo.sortOrder,
      })),
    });
  }

  return ok(paginate(data, { ...pagination, skip: 0 }, rows.length));
};

/** PATCH /admin/sites/:id/photos */
export const replaceSitePhotos: MutationHandler = async ({ ctx, user, params, body }) => {
  const admin = requireRole(user, "admin");
  const siteId = requireParam(params, "id");

  const input = asObject(body);
  assertKeys(input, ["photos"]);
  const rawPhotos = reqArray(input.photos, "photos", 0, 20);
  const photos = rawPhotos.map((raw, index) => {
    const photo = asObject(raw, `photos.${index}`);
    assertKeys(photo, ["url", "sortOrder"], `photos.${index}`);
    return {
      url: reqString(photo.url, `photos.${index}.url`, 1, 500),
      sortOrder: optInt(photo.sortOrder, `photos.${index}.sortOrder`, 0, 100),
    };
  });

  const existing = await ctx.db
    .query("sites")
    .withIndex("by_legacyId", (q) => q.eq("id", siteId))
    .unique();
  if (!existing) throw notFound("SITE_NOT_FOUND", "That heritage site was not found.");

  const current = await ctx.db
    .query("sitePhotos")
    .withIndex("by_site_sort", (q) => q.eq("siteId", siteId))
    .collect();
  for (const photo of current) await ctx.db.delete(photo._id);

  const createdAt = now();
  for (let index = 0; index < photos.length; index += 1) {
    const photo = photos[index];
    await ctx.db.insert("sitePhotos", {
      id: await nextId(ctx),
      siteId,
      url: photo.url,
      sortOrder: photo.sortOrder ?? index,
      createdAt,
    });
  }

  await writeAudit(ctx, {
    actorId: admin.id,
    action: "admin.site.photos.update",
    targetType: "site",
    targetId: siteId,
    details: { count: photos.length },
  });

  return ok({ data: await mapAdminSite(ctx, existing) });
};

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

/** GET /admin/events */
export const adminEvents: QueryHandler = async ({ ctx, user, query }) => {
  requireRole(user, "admin");

  const pagination = parsePagination(query);
  const needle = qString(query.q)?.toLowerCase();

  let rows = await ctx.db.query("events").collect();
  if (needle) {
    rows = rows.filter(
      (event) =>
        event.name.toLowerCase().includes(needle) ||
        (event.nameNe ?? "").toLowerCase().includes(needle) ||
        event.city.toLowerCase().includes(needle),
    );
  }
  rows.sort((a, b) => b.startDate - a.startDate);

  const page = rows.slice(pagination.skip, pagination.skip + pagination.take);
  const data = [];
  for (const event of page) {
    const days = await ctx.db
      .query("eventDays")
      .withIndex("by_event_day", (q) => q.eq("eventId", event.id))
      .collect();
    days.sort((a, b) => a.dayNumber - b.dayNumber);
    data.push(mapAdminEvent(event, days));
  }

  return ok(paginate(data, { ...pagination, skip: 0 }, rows.length));
};

/** PATCH /admin/events/:id */
export const updateAdminEvent: MutationHandler = async ({ ctx, user, params, body }) => {
  const admin = requireRole(user, "admin");
  const eventId = requireParam(params, "id");

  const input = asObject(body);
  assertKeys(input, [
    "name",
    "nameNe",
    "description",
    "startDate",
    "endDate",
    "nepaliDateText",
    "city",
    "verifiedBy",
    "active",
  ]);
  if (Object.keys(input).length === 0) {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: ["Send at least one field to update."],
      fieldErrors: {},
    });
  }

  const existing = await ctx.db
    .query("events")
    .withIndex("by_legacyId", (q) => q.eq("id", eventId))
    .unique();
  if (!existing) throw notFound("EVENT_NOT_FOUND", "That festival was not found.");

  const patch: Partial<Doc<"events">> = {};

  const name = optString(input.name, "name", 3, 160);
  if (name !== undefined) patch.name = name;

  if (input.nameNe === null) patch.nameNe = null;
  else {
    const nameNe = optString(input.nameNe, "nameNe", 0, 160);
    if (nameNe !== undefined) patch.nameNe = nameNe;
  }

  const description = optString(input.description, "description", 20, 5000);
  if (description !== undefined) patch.description = description;

  if (input.startDate !== undefined) {
    patch.startDate = isoDateTime(input.startDate, "startDate");
  }
  if (input.endDate !== undefined) {
    patch.endDate = isoDateTime(input.endDate, "endDate");
  }
  if (
    input.startDate !== undefined &&
    input.endDate !== undefined &&
    (patch.startDate as number) > (patch.endDate as number)
  ) {
    throw conflict("INVALID_EVENT_DATES", "endDate must be on or after startDate.");
  }

  const nepaliDateText = optString(input.nepaliDateText, "nepaliDateText", 2, 80);
  if (nepaliDateText !== undefined) patch.nepaliDateText = nepaliDateText;

  const city = optString(input.city, "city", 2, 80);
  if (city !== undefined) patch.city = city;

  const active = optBoolean(input.active, "active");
  if (active !== undefined) patch.active = active;

  if (input.verifiedBy !== undefined) {
    if (input.verifiedBy === null) {
      patch.verifiedBy = null;
      patch.verifiedAt = null;
    } else {
      const verifiedBy = reqString(input.verifiedBy, "verifiedBy", 0, 120);
      patch.verifiedBy = verifiedBy;
      patch.verifiedAt = verifiedBy ? now() : null;
    }
  }

  await ctx.db.patch(existing._id, patch);

  await writeAudit(ctx, {
    actorId: admin.id,
    action: "admin.event.update",
    targetType: "event",
    targetId: eventId,
    details: { fields: Object.keys(input) },
  });

  const updated = (await ctx.db.get(existing._id)) ?? existing;
  const days = await ctx.db
    .query("eventDays")
    .withIndex("by_event_day", (q) => q.eq("eventId", eventId))
    .collect();
  days.sort((a, b) => a.dayNumber - b.dayNumber);
  return ok({ data: mapAdminEvent(updated, days) });
};

// ---------------------------------------------------------------------------
// Audit log
// ---------------------------------------------------------------------------

/** GET /admin/audit-logs */
export const adminAuditLogs: QueryHandler = async ({ ctx, user, query }) => {
  requireRole(user, "admin");

  const pagination = parsePagination(query);
  const action = qString(query.action);
  const targetType = qString(query.targetType);

  let rows = await ctx.db.query("auditLogs").collect();
  if (action) rows = rows.filter((row) => row.action.includes(action));
  if (targetType) rows = rows.filter((row) => row.targetType === targetType);
  rows.sort((a, b) => b.createdAt - a.createdAt);

  const page = rows.slice(pagination.skip, pagination.skip + pagination.take);
  const data = [];
  for (const row of page) {
    let actor: { id: number; name: string; email: string } | null = null;
    if (row.actorId !== null) {
      const account = await ctx.db
        .query("users")
        .withIndex("by_legacyId", (q) => q.eq("id", row.actorId as number))
        .unique();
      if (account) actor = { id: account.id, name: account.name, email: account.email };
    }
    data.push({
      id: row.id,
      action: row.action,
      targetType: row.targetType,
      targetId: row.targetId,
      details: row.details,
      createdAt: iso(row.createdAt),
      actor,
    });
  }

  return ok(paginate(data, { ...pagination, skip: 0 }, rows.length));
};
