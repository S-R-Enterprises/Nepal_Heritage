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
import { requireRole, type Ctx } from "../lib/auth";
import { writeAudit } from "../lib/audit";
import { parsePagination } from "../lib/constants";
import { nextId } from "../lib/ids";
import { dateOnly, iso, parseDateOnly, startOfUtcDay, utcMidnight } from "../lib/time";
import { awardXp } from "../lib/xp";
import type { Doc } from "../_generated/dataModel";

const XP_BLOCKING_FLAGS = ["mocked_location", "near_duplicate"];

function haversineMeters(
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
  return 6371000 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

async function mapAdminGem(ctx: Ctx, gem: Doc<"gems">) {
  const photos = await ctx.db
    .query("gemPhotos")
    .withIndex("by_gem", (q) => q.eq("gemId", gem.id))
    .collect();
  photos.sort((a, b) => a.id - b.id);
  const submitter = await ctx.db
    .query("users")
    .withIndex("by_numeric_id", (q) => q.eq("id", gem.submittedBy))
    .unique();
  const hasOriginal =
    gem.originalLatitude !== undefined && gem.originalLongitude !== undefined;
  return {
    id: gem.id,
    name: gem.name,
    description: gem.description,
    category: gem.category,
    latitude: gem.latitude,
    longitude: gem.longitude,
    status: gem.status,
    reviewNote: gem.reviewNote ?? null,
    reviewedAt: iso(gem.reviewedAt),
    createdAt: iso(gem.createdAt),
    photos: photos.map((photo) => ({
      id: photo.id,
      url: photo.url,
      storageKey: photo.storageKey ?? null,
      processedKey: photo.processedKey ?? null,
      status: photo.status,
    })),
    submittedBy: submitter?.nickname ?? submitter?.name ?? "Traveller",
    submitterEmail: submitter?.email ?? null,
    localUuid: gem.clientUuid ?? null,
    source: gem.source,
    accuracyM: gem.accuracyM ?? null,
    capturedAt: iso(gem.capturedAt),
    receivedAt: iso(gem.receivedAt),
    isMocked: gem.isMocked,
    isSacred: gem.isSacred,
    flags: gem.flags,
    originalLatitude: hasOriginal ? gem.originalLatitude : null,
    originalLongitude: hasOriginal ? gem.originalLongitude : null,
    pinMovedM: hasOriginal
      ? Math.round(
          haversineMeters(
            gem.originalLatitude!,
            gem.originalLongitude!,
            gem.latitude,
            gem.longitude,
          ),
        )
      : null,
    publishedAt: iso(gem.publishedAt),
  };
}

export const summary = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "admin");
    if ("error" in auth) return auth.error;
    const today = startOfUtcDay();
    const [gems, bookings, users] = await Promise.all([
      ctx.db.query("gems").collect(),
      ctx.db.query("bookings").collect(),
      ctx.db.query("users").collect(),
    ]);
    const refunds = bookings.filter((row) => row.status === "refunded").length;
    return ok({
      pendingGems: gems.filter((row) => row.status === "pending").length,
      bookingsToday: bookings.filter((row) => row.createdAt >= today).length,
      revenueTodayNpr: bookings
        .filter((row) => row.status === "paid" && row.createdAt >= today)
        .reduce((sum, row) => sum + row.totalNpr, 0),
      operators: users.filter(
        (row) => row.role === "operator" && !row.deletedAt,
      ).length,
      refunds,
    });
  },
});

export const gems = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "admin");
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const pagination = parsePagination(query);
    const requested = readString(query.status) ?? "pending";
    const status =
      requested === "pending_review" ? "pending" : requested;
    if (
      status !== "pending" &&
      status !== "approved" &&
      status !== "rejected" &&
      status !== "needs_changes"
    ) {
      return validationError("Choose a valid review status.");
    }
    const q = readString(query.q)?.trim().toLowerCase();

    let rows = await ctx.db
      .query("gems")
      .withIndex("by_status_created", (item) => item.eq("status", status))
      .collect();
    if (q) {
      rows = rows.filter(
        (gem) =>
          gem.name.toLowerCase().includes(q) ||
          gem.description.toLowerCase().includes(q),
      );
    }
    rows.sort((a, b) => {
      const aSacred = a.flags.includes("sacred_or_private") ? 1 : 0;
      const bSacred = b.flags.includes("sacred_or_private") ? 1 : 0;
      return (
        bSacred - aSacred ||
        a.receivedAt - b.receivedAt ||
        a.id - b.id
      );
    });
    const total = rows.length;
    const page = rows.slice(
      pagination.skip,
      pagination.skip + pagination.take,
    );
    return paged(
      await Promise.all(page.map((gem) => mapAdminGem(ctx, gem))),
      pagination.page,
      pagination.pageSize,
      total,
    );
  },
});

export const reviewGem = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "admin");
    if ("error" in auth) return auth.error;
    const admin = auth.user;
    const id = readNumber(isRecord(args.query) ? args.query.id : undefined);
    if (!id) return fail(404, "GEM_NOT_FOUND", "That hidden gem was not found.");
    const existing = await ctx.db
      .query("gems")
      .withIndex("by_numeric_id", (q) => q.eq("id", id))
      .unique();
    if (!existing) {
      return fail(404, "GEM_NOT_FOUND", "That hidden gem was not found.");
    }
    const input = isRecord(args.body) ? args.body : {};
    const decision = readString(input.decision);
    if (
      decision !== "approved" &&
      decision !== "rejected" &&
      decision !== "needs_changes"
    ) {
      return validationError("Choose a review decision.");
    }
    const reviewNote = readString(input.reviewNote)?.trim() ?? null;
    if (
      (decision === "rejected" || decision === "needs_changes") &&
      !reviewNote
    ) {
      return validationError(
        "Give the contributor a reason before rejecting or requesting changes.",
        {
          reviewNote: [
            "Give the contributor a reason before rejecting or requesting changes.",
          ],
        },
      );
    }

    const photos = await ctx.db
      .query("gemPhotos")
      .withIndex("by_gem", (q) => q.eq("gemId", id))
      .collect();
    const unprocessedCameraPhotos = photos.some(
      (photo) => photo.storageKey !== undefined && photo.status !== "ready",
    );
    if (decision === "approved" && unprocessedCameraPhotos) {
      return fail(
        409,
        "PHOTOS_NOT_READY",
        "Wait for the photos to finish processing before publishing this gem.",
      );
    }

    const clearAll = readBoolean(input.clearAllFlags) ?? false;
    const clearFlags = readStringArray(input.clearFlags) ?? [];
    const clearedFlags = clearAll ? [...existing.flags] : clearFlags;
    const remainingFlags = existing.flags.filter(
      (flag) => !clearedFlags.includes(flag),
    );

    const editedLatitude = readNumber(input.latitude) ?? existing.latitude;
    const editedLongitude = readNumber(input.longitude) ?? existing.longitude;
    const finalName = readString(input.name)?.trim() ?? existing.name;
    const categoryRaw = readString(input.category) ?? existing.category;
    if (
      categoryRaw !== "viewpoint" &&
      categoryRaw !== "temple" &&
      categoryRaw !== "eatery" &&
      categoryRaw !== "trail" &&
      categoryRaw !== "other"
    ) {
      return validationError("Choose a valid category.");
    }
    const category = categoryRaw;
    if (decision === "approved" && !finalName) {
      return fail(
        400,
        "GEM_DETAILS_REQUIRED",
        "Add a place name and category before publishing this gem.",
      );
    }

    const pinMovedFar =
      existing.originalLatitude !== undefined &&
      existing.originalLongitude !== undefined &&
      haversineMeters(
        existing.originalLatitude,
        existing.originalLongitude,
        editedLatitude,
        editedLongitude,
      ) > 500;
    const finalFlags = [...remainingFlags];
    if (pinMovedFar && !finalFlags.includes("moved_pin_far")) {
      finalFlags.push("moved_pin_far");
    }
    const isSacredRaw = readBoolean(input.isSacred);
    if (isSacredRaw === true && !finalFlags.includes("sacred_or_private")) {
      finalFlags.push("sacred_or_private");
    }
    if (isSacredRaw === false) {
      const index = finalFlags.indexOf("sacred_or_private");
      if (index >= 0) finalFlags.splice(index, 1);
    }

    const canAward =
      decision === "approved" &&
      existing.status !== "approved" &&
      !remainingFlags.some((flag) => XP_BLOCKING_FLAGS.includes(flag));

    const now = Date.now();
    await ctx.db.patch(existing._id, {
      name: finalName,
      description: readString(input.description) ?? existing.description,
      category,
      latitude: editedLatitude,
      longitude: editedLongitude,
      isSacred: isSacredRaw ?? existing.isSacred,
      source: pinMovedFar ? "camera_adjusted" : existing.source,
      status: decision,
      reviewNote: reviewNote ?? undefined,
      reviewedBy: admin.id,
      reviewedAt: now,
      flags: finalFlags,
      publishedAt:
        decision === "approved" ? existing.publishedAt ?? now : undefined,
    });

    const submitter = await ctx.db
      .query("users")
      .withIndex("by_numeric_id", (q) => q.eq("id", existing.submittedBy))
      .unique();
    const xp = canAward && submitter
      ? await awardXp(ctx, submitter, "gem_approved", existing.id)
      : null;

    await ctx.db.insert("gemStatusEvents", {
      id: await nextId(ctx, "gemStatusEvents"),
      gemId: existing.id,
      fromStatus: existing.status,
      toStatus: decision,
      actorId: admin.id,
      reason: reviewNote ?? undefined,
      createdAt: now,
    });

    await writeAudit(ctx, {
      actorId: admin.id,
      action: "admin.gem.review",
      targetType: "gem",
      targetId: existing.id,
      details: {
        decision,
        previousStatus: existing.status,
        reviewNote,
        clearedFlags,
        remainingFlags: finalFlags,
        pinMovedFar,
        xpAwarded: xp?.points ?? 0,
        xpSuppressed: !canAward && decision === "approved",
      },
    });

    const gem = (await ctx.db.get(existing._id))!;
    return ok({
      gem: await mapAdminGem(ctx, gem),
      xp,
      flags: finalFlags,
      xpSuppressed: !canAward && decision === "approved",
    });
  },
});

async function mapAdminBooking(ctx: Ctx, booking: Doc<"bookings">) {
  const user = await ctx.db
    .query("users")
    .withIndex("by_numeric_id", (q) => q.eq("id", booking.userId))
    .unique();
  const items = await ctx.db
    .query("bookingItems")
    .withIndex("by_booking", (q) => q.eq("bookingId", booking.id))
    .collect();
  items.sort((a, b) => a.id - b.id);
  const sites: string[] = [];
  let ticketCount = 0;
  let usedTickets = 0;
  for (const item of items) {
    const ticketType = await ctx.db
      .query("ticketTypes")
      .withIndex("by_numeric_id", (q) => q.eq("id", item.ticketTypeId))
      .unique();
    if (!ticketType) continue;
    const site = await ctx.db
      .query("sites")
      .withIndex("by_numeric_id", (q) => q.eq("id", ticketType.siteId))
      .unique();
    if (site && !sites.includes(site.name)) sites.push(site.name);
    const tickets = await ctx.db
      .query("tickets")
      .withIndex("by_item", (q) => q.eq("bookingItemId", item.id))
      .collect();
    ticketCount += tickets.length;
    usedTickets += tickets.filter((ticket) => ticket.status === "used").length;
  }
  const payments = await ctx.db
    .query("payments")
    .withIndex("by_booking", (q) => q.eq("bookingId", booking.id))
    .collect();
  payments.sort((a, b) => b.createdAt - a.createdAt);
  return {
    id: booking.id,
    status: booking.status,
    visitDate: dateOnly(booking.visitDate),
    totalNpr: booking.totalNpr,
    createdAt: iso(booking.createdAt),
    holdExpiresAt: iso(booking.holdExpiresAt),
    idempotencyKey: booking.idempotencyKey ?? null,
    user: {
      id: user?.id ?? booking.userId,
      name: user?.name ?? "Traveller",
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

export const bookings = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "admin");
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const pagination = parsePagination(query);
    const status = readString(query.status);
    if (
      status !== undefined &&
      status !== "pending" &&
      status !== "paid" &&
      status !== "cancelled" &&
      status !== "expired" &&
      status !== "refunded"
    ) {
      return validationError("Choose a valid booking status.");
    }
    const q = readString(query.q)?.trim().toLowerCase();
    const qId = q && /^\d+$/.test(q) ? Number(q) : null;

    let rows = await ctx.db.query("bookings").collect();
    if (status) rows = rows.filter((row) => row.status === status);
    if (q) {
      const matches = new Set<number>();
      const allUsers = await ctx.db.query("users").collect();
      for (const user of allUsers) {
        if (
          user.email.toLowerCase().includes(q) ||
          user.name.toLowerCase().includes(q) ||
          (user.nickname ?? "").toLowerCase().includes(q)
        ) {
          matches.add(user.id);
        }
      }
      rows = rows.filter(
        (row) =>
          (qId !== null && row.id === qId) ||
          (row.idempotencyKey ?? "").toLowerCase().includes(q) ||
          matches.has(row.userId),
      );
    }
    rows.sort((a, b) => b.createdAt - a.createdAt);
    const total = rows.length;
    const page = rows.slice(
      pagination.skip,
      pagination.skip + pagination.take,
    );
    return paged(
      await Promise.all(page.map((row) => mapAdminBooking(ctx, row))),
      pagination.page,
      pagination.pageSize,
      total,
    );
  },
});

export const refundBooking = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "admin");
    if ("error" in auth) return auth.error;
    const admin = auth.user;
    const id = readNumber(isRecord(args.query) ? args.query.id : undefined);
    if (!id) return fail(404, "BOOKING_NOT_FOUND", "That booking was not found.");
    const input = isRecord(args.body) ? args.body : {};
    const reason = readString(input.reason)?.trim();
    if (!reason || reason.length < 3) {
      return validationError("Give a reason for the refund.", {
        reason: ["Give a reason for the refund."],
      });
    }
    const booking = await ctx.db
      .query("bookings")
      .withIndex("by_numeric_id", (q) => q.eq("id", id))
      .unique();
    if (!booking) {
      return fail(404, "BOOKING_NOT_FOUND", "That booking was not found.");
    }
    if (booking.status === "refunded") {
      return ok(await mapAdminBooking(ctx, booking));
    }
    if (booking.status !== "paid") {
      return fail(
        409,
        "BOOKING_NOT_REFUNDABLE",
        "Only a paid booking can be refunded.",
      );
    }
    await ctx.db.patch(booking._id, { status: "refunded" });
    const payments = await ctx.db
      .query("payments")
      .withIndex("by_booking", (q) => q.eq("bookingId", booking.id))
      .collect();
    for (const payment of payments) {
      if (payment.status === "success") {
        await ctx.db.patch(payment._id, {
          status: "refunded",
          updatedAt: Date.now(),
        });
      }
    }
    const items = await ctx.db
      .query("bookingItems")
      .withIndex("by_booking", (q) => q.eq("bookingId", booking.id))
      .collect();
    for (const item of items) {
      const tickets = await ctx.db
        .query("tickets")
        .withIndex("by_item", (q) => q.eq("bookingItemId", item.id))
        .collect();
      for (const ticket of tickets) {
        if (ticket.status === "valid") {
          await ctx.db.patch(ticket._id, { status: "cancelled" });
        }
      }
    }
    await writeAudit(ctx, {
      actorId: admin.id,
      action: "admin.payment.refund",
      targetType: "booking",
      targetId: booking.id,
      details: {
        bookingId: String(booking.id),
        reason,
        amountNpr: booking.totalNpr,
        mode: process.env.PAYMENTS_MODE === "live" ? "gateway" : "mock",
      },
    });
    return ok(await mapAdminBooking(ctx, (await ctx.db.get(booking._id))!));
  },
});

function mapAdminUser(user: Doc<"users">) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    nickname: user.nickname ?? null,
    countryCode: user.countryCode,
    role: user.role,
    totalXp: user.totalXp,
    levelNo: user.levelNo,
    createdAt: iso(user.createdAt),
    deleted: Boolean(user.deletedAt),
  };
}

export const users = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "admin");
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const pagination = parsePagination(query);
    const role = readString(query.role);
    if (
      role !== undefined &&
      role !== "traveler" &&
      role !== "operator" &&
      role !== "admin"
    ) {
      return validationError("Choose a valid role.");
    }
    const q = readString(query.q)?.trim().toLowerCase();
    let rows = await ctx.db.query("users").collect();
    if (role) rows = rows.filter((user) => user.role === role);
    if (q) {
      rows = rows.filter(
        (user) =>
          user.name.toLowerCase().includes(q) ||
          user.email.toLowerCase().includes(q) ||
          (user.nickname ?? "").toLowerCase().includes(q),
      );
    }
    rows.sort((a, b) => b.createdAt - a.createdAt);
    const total = rows.length;
    const page = rows.slice(
      pagination.skip,
      pagination.skip + pagination.take,
    );
    return paged(
      page.map(mapAdminUser),
      pagination.page,
      pagination.pageSize,
      total,
    );
  },
});

export const setUserRole = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "admin");
    if ("error" in auth) return auth.error;
    const admin = auth.user;
    const id = readNumber(isRecord(args.query) ? args.query.id : undefined);
    if (!id) return fail(404, "USER_NOT_FOUND", "That user was not found.");
    if (id === admin.id) {
      return fail(
        409,
        "CANNOT_CHANGE_OWN_ROLE",
        "You cannot change your own role.",
      );
    }
    const input = isRecord(args.body) ? args.body : {};
    const role = readString(input.role);
    if (role !== "traveler" && role !== "operator" && role !== "admin") {
      return validationError("Choose a valid role.");
    }
    const target = await ctx.db
      .query("users")
      .withIndex("by_numeric_id", (q) => q.eq("id", id))
      .unique();
    if (!target) return fail(404, "USER_NOT_FOUND", "That user was not found.");

    let siteIds: number[] | undefined;
    if (Array.isArray(input.siteIds)) {
      siteIds = [];
      for (const raw of input.siteIds) {
        const siteId = readNumber(raw);
        if (!siteId) return validationError("Choose valid heritage sites.");
        siteIds.push(siteId);
      }
      const allSites = await ctx.db.query("sites").collect();
      const known = new Set(allSites.map((site) => site.id));
      if (siteIds.some((siteId) => !known.has(siteId))) {
        return fail(
          404,
          "SITE_NOT_FOUND",
          "One of those heritage sites was not found.",
        );
      }
    }
    const effectiveSiteIds = role === "operator" ? siteIds : undefined;
    if (target.role === role && effectiveSiteIds === undefined) {
      return ok(mapAdminUser(target));
    }
    if (target.role === "admin" && role !== "admin") {
      const allUsers = await ctx.db.query("users").collect();
      const adminCount = allUsers.filter(
        (user) => user.role === "admin" && !user.deletedAt,
      ).length;
      if (adminCount <= 1) {
        return fail(409, "LAST_ADMIN", "At least one admin must remain.");
      }
    }

    await ctx.db.patch(target._id, { role });
    const existing = await ctx.db
      .query("operatorSites")
      .withIndex("by_user", (q) => q.eq("userId", target.id))
      .collect();
    for (const row of existing) await ctx.db.delete(row._id);
    if (role === "operator" && effectiveSiteIds) {
      for (const siteId of effectiveSiteIds) {
        await ctx.db.insert("operatorSites", {
          userId: target.id,
          siteId,
          createdAt: Date.now(),
        });
      }
    }
    await writeAudit(ctx, {
      actorId: admin.id,
      action: "admin.user.role",
      targetType: "user",
      targetId: target.id,
      details: {
        from: target.role,
        to: role,
        assignedSiteIds: effectiveSiteIds?.map(String) ?? null,
      },
    });
    return ok(mapAdminUser((await ctx.db.get(target._id))!));
  },
});

async function mapAdminHotel(ctx: Ctx, hotel: Doc<"hotels">) {
  const site = await ctx.db
    .query("sites")
    .withIndex("by_numeric_id", (q) => q.eq("id", hotel.siteId))
    .unique();
  return {
    id: hotel.id,
    name: hotel.name,
    hotelType: hotel.hotelType,
    starGrade: hotel.starGrade ?? null,
    locallyOwned: hotel.locallyOwned,
    sponsored: hotel.sponsored,
    licenseVerified: hotel.licenseVerified,
    contact: hotel.contact ?? null,
    url: hotel.url ?? null,
    siteId: hotel.siteId,
    siteName: site?.name ?? "",
  };
}

export const hotels = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "admin");
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const pagination = parsePagination(query);
    const verified = readBoolean(query.verified);
    const q = readString(query.q)?.trim().toLowerCase();
    let rows = await ctx.db.query("hotels").collect();
    if (verified !== undefined) {
      rows = rows.filter((hotel) => hotel.licenseVerified === verified);
    }
    if (q) {
      const allSites = await ctx.db.query("sites").collect();
      rows = rows.filter((hotel) => {
        const site = allSites.find((row) => row.id === hotel.siteId);
        return (
          hotel.name.toLowerCase().includes(q) ||
          (site?.name ?? "").toLowerCase().includes(q)
        );
      });
    }
    rows.sort((a, b) => {
      if (a.licenseVerified !== b.licenseVerified) {
        return a.licenseVerified ? 1 : -1;
      }
      return a.name.localeCompare(b.name);
    });
    const total = rows.length;
    const page = rows.slice(
      pagination.skip,
      pagination.skip + pagination.take,
    );
    return paged(
      await Promise.all(page.map((hotel) => mapAdminHotel(ctx, hotel))),
      pagination.page,
      pagination.pageSize,
      total,
    );
  },
});

export const verifyHotel = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "admin");
    if ("error" in auth) return auth.error;
    const id = readNumber(isRecord(args.query) ? args.query.id : undefined);
    if (!id) return fail(404, "HOTEL_NOT_FOUND", "That hotel was not found.");
    const input = isRecord(args.body) ? args.body : {};
    const verified = readBoolean(input.verified);
    if (verified === undefined) {
      return validationError("Choose a verification state.");
    }
    const hotel = await ctx.db
      .query("hotels")
      .withIndex("by_numeric_id", (q) => q.eq("id", id))
      .unique();
    if (!hotel) return fail(404, "HOTEL_NOT_FOUND", "That hotel was not found.");
    await ctx.db.patch(hotel._id, { licenseVerified: verified });
    await writeAudit(ctx, {
      actorId: auth.user.id,
      action: "admin.hotel.verify",
      targetType: "hotel",
      targetId: hotel.id,
      details: { verified, previous: hotel.licenseVerified },
    });
    return ok(await mapAdminHotel(ctx, (await ctx.db.get(hotel._id))!));
  },
});

export const sites = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "admin");
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const pagination = parsePagination(query);
    const q = readString(query.q)?.trim().toLowerCase();
    let rows = await ctx.db.query("sites").collect();
    if (q) {
      rows = rows.filter(
        (site) =>
          site.name.toLowerCase().includes(q) ||
          (site.nameNe ?? "").toLowerCase().includes(q),
      );
    }
    rows.sort((a, b) => a.name.localeCompare(b.name));
    const total = rows.length;
    const page = rows.slice(
      pagination.skip,
      pagination.skip + pagination.take,
    );
    const views = [];
    for (const site of page) {
      const photos = await ctx.db
        .query("sitePhotos")
        .withIndex("by_site", (q) => q.eq("siteId", site.id))
        .collect();
      photos.sort((a, b) => a.sortOrder - b.sortOrder);
      views.push({
        id: site.id,
        name: site.name,
        nameNe: site.nameNe ?? null,
        heritageType: site.heritageType,
        active: site.active,
        photos: photos.map((photo) => ({
          id: photo.id,
          url: photo.url,
          sortOrder: photo.sortOrder,
        })),
      });
    }
    return paged(views, pagination.page, pagination.pageSize, total);
  },
});

export const updateSitePhotos = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "admin");
    if ("error" in auth) return auth.error;
    const id = readNumber(isRecord(args.query) ? args.query.id : undefined);
    if (!id) {
      return fail(404, "SITE_NOT_FOUND", "That heritage site was not found.");
    }
    const site = await ctx.db
      .query("sites")
      .withIndex("by_numeric_id", (q) => q.eq("id", id))
      .unique();
    if (!site) {
      return fail(404, "SITE_NOT_FOUND", "That heritage site was not found.");
    }
    const input = isRecord(args.body) ? args.body : {};
    if (!Array.isArray(input.photos)) {
      return validationError("Send the photos to keep.");
    }
    if (input.photos.length > 20) {
      return validationError("Use up to 20 photos.");
    }
    const photos = [];
    for (const raw of input.photos) {
      const row = isRecord(raw) ? raw : {};
      const url = readString(row.url)?.trim();
      if (!url || !/^https:\/\//i.test(url)) {
        return validationError("Photo URLs must use HTTPS.");
      }
      const sortOrder = readNumber(row.sortOrder);
      photos.push({ url, sortOrder });
    }

    const existing = await ctx.db
      .query("sitePhotos")
      .withIndex("by_site", (q) => q.eq("siteId", site.id))
      .collect();
    for (const photo of existing) await ctx.db.delete(photo._id);
    const now = Date.now();
    for (const [index, photo] of photos.entries()) {
      await ctx.db.insert("sitePhotos", {
        id: await nextId(ctx, "sitePhotos"),
        siteId: site.id,
        url: photo.url,
        sortOrder: photo.sortOrder ?? index,
        createdAt: now,
      });
    }
    await writeAudit(ctx, {
      actorId: auth.user.id,
      action: "admin.site.photos.update",
      targetType: "site",
      targetId: site.id,
      details: { count: photos.length },
    });
    const saved = await ctx.db
      .query("sitePhotos")
      .withIndex("by_site", (q) => q.eq("siteId", site.id))
      .collect();
    saved.sort((a, b) => a.sortOrder - b.sortOrder);
    return ok({
      id: site.id,
      photos: saved.map((photo) => ({
        id: photo.id,
        url: photo.url,
        sortOrder: photo.sortOrder,
      })),
    });
  },
});

async function mapAdminEvent(ctx: Ctx, event: Doc<"events">) {
  const days = await ctx.db
    .query("eventDays")
    .withIndex("by_event", (q) => q.eq("eventId", event.id))
    .collect();
  days.sort((a, b) => a.dayNumber - b.dayNumber);
  return {
    id: event.id,
    name: event.name,
    nameNe: event.nameNe ?? null,
    description: event.description,
    startDate: dateOnly(event.startDate),
    endDate: dateOnly(event.endDate),
    nepaliDateText: event.nepaliDateText,
    city: event.city,
    verifiedBy: event.verifiedBy ?? null,
    verifiedAt: iso(event.verifiedAt),
    active: event.active,
    days: days.map((day) => ({
      id: day.id,
      dayNumber: day.dayNumber,
      date: dateOnly(day.date),
      title: day.title,
      place: day.place,
      latitude: day.latitude ?? null,
      longitude: day.longitude ?? null,
      startTime: day.startTime ?? null,
      notes: day.notes ?? null,
    })),
  };
}

export const events = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "admin");
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const pagination = parsePagination(query);
    const q = readString(query.q)?.trim().toLowerCase();
    let rows = await ctx.db.query("events").collect();
    if (q) {
      rows = rows.filter(
        (event) =>
          event.name.toLowerCase().includes(q) ||
          (event.nameNe ?? "").toLowerCase().includes(q) ||
          event.city.toLowerCase().includes(q),
      );
    }
    rows.sort((a, b) => b.startDate - a.startDate);
    const total = rows.length;
    const page = rows.slice(
      pagination.skip,
      pagination.skip + pagination.take,
    );
    return paged(
      await Promise.all(page.map((event) => mapAdminEvent(ctx, event))),
      pagination.page,
      pagination.pageSize,
      total,
    );
  },
});

function parseDateInput(value: unknown): number | null {
  if (typeof value !== "string") return null;
  if (/^\d{4}-\d{2}-\d{2}$/.test(value)) return parseDateOnly(value);
  const ms = Date.parse(value);
  return Number.isFinite(ms) ? utcMidnight(ms) : null;
}

export const updateEvent = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "admin");
    if ("error" in auth) return auth.error;
    const id = readNumber(isRecord(args.query) ? args.query.id : undefined);
    if (!id) return fail(404, "EVENT_NOT_FOUND", "That festival was not found.");
    const event = await ctx.db
      .query("events")
      .withIndex("by_numeric_id", (q) => q.eq("id", id))
      .unique();
    if (!event) {
      return fail(404, "EVENT_NOT_FOUND", "That festival was not found.");
    }
    const input = isRecord(args.body) ? args.body : {};
    const patch: Partial<Doc<"events">> = {};

    for (const field of [
      "name",
      "description",
      "nepaliDateText",
      "city",
    ] as const) {
      if (input[field] !== undefined) {
        const value = readString(input[field])?.trim();
        if (!value) return validationError(`Enter a valid ${field}.`);
        patch[field] = value;
      }
    }
    if (input.nameNe !== undefined) {
      patch.nameNe = input.nameNe === null ? undefined : readString(input.nameNe);
    }
    if (input.startDate !== undefined) {
      const startDate = parseDateInput(input.startDate);
      if (startDate === null) return validationError("Use a valid start date.");
      patch.startDate = startDate;
    }
    if (input.endDate !== undefined) {
      const endDate = parseDateInput(input.endDate);
      if (endDate === null) return validationError("Use a valid end date.");
      patch.endDate = endDate;
    }
    if (input.verifiedBy !== undefined) {
      const verifiedBy =
        input.verifiedBy === null ? undefined : readString(input.verifiedBy);
      patch.verifiedBy = verifiedBy;
      patch.verifiedAt = verifiedBy ? Date.now() : undefined;
    }
    if (input.active !== undefined) {
      const active = readBoolean(input.active);
      if (active === undefined) return validationError("Choose an active state.");
      patch.active = active;
    }

    const startDate = patch.startDate ?? event.startDate;
    const endDate = patch.endDate ?? event.endDate;
    if (startDate > endDate) {
      return fail(
        409,
        "INVALID_EVENT_DATES",
        "endDate must be on or after startDate.",
      );
    }
    if (Object.keys(patch).length === 0) {
      return validationError("Send at least one field to update.");
    }
    await ctx.db.patch(event._id, patch);
    await writeAudit(ctx, {
      actorId: auth.user.id,
      action: "admin.event.update",
      targetType: "event",
      targetId: event.id,
      details: { fields: Object.keys(patch) },
    });
    return ok(await mapAdminEvent(ctx, (await ctx.db.get(event._id))!));
  },
});

export const auditLogs = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "admin");
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const pagination = parsePagination(query);
    const action = readString(query.action)?.trim().toLowerCase();
    const targetType = readString(query.targetType)?.trim().toLowerCase();
    let rows = await ctx.db.query("auditLogs").collect();
    if (action) {
      rows = rows.filter((row) =>
        row.action.toLowerCase().includes(action),
      );
    }
    if (targetType) {
      rows = rows.filter(
        (row) => row.targetType.toLowerCase() === targetType,
      );
    }
    rows.sort((a, b) => b.createdAt - a.createdAt);
    const total = rows.length;
    const page = rows.slice(
      pagination.skip,
      pagination.skip + pagination.take,
    );
    const views = [];
    for (const row of page) {
      const actor = row.actorId
        ? await ctx.db
            .query("users")
            .withIndex("by_numeric_id", (q) => q.eq("id", row.actorId!))
            .unique()
        : null;
      views.push({
        id: row.id,
        action: row.action,
        targetType: row.targetType,
        targetId: row.targetId,
        details: row.details ?? null,
        createdAt: iso(row.createdAt),
        actor: actor
          ? { id: actor.id, name: actor.name, email: actor.email }
          : null,
      });
    }
    return paged(views, pagination.page, pagination.pageSize, total);
  },
});
