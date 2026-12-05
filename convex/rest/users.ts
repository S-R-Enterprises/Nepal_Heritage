import { conflict, noContent, ok } from "../lib/errors";
import { requireUser } from "../lib/auth";
import { publicUser } from "../lib/maps";
import { iso, now } from "../lib/time";
import {
  asObject,
  assertKeys,
  optBoolean,
  optEnum,
  optString,
  reqString,
} from "../lib/validate";
import type { MutationHandler, QueryHandler } from "./types";

/** GET /me */
export const me: QueryHandler = async ({ ctx, user }) => {
  const current = requireUser(user);
  return ok({ data: publicUser(current) });
};

/** PATCH /me */
export const patchMe: MutationHandler = async ({ ctx, user, body }) => {
  const current = requireUser(user);
  const input = asObject(body);
  assertKeys(input, [
    "name",
    "phone",
    "countryCode",
    "language",
    "nickname",
    "leaderboardOptIn",
  ]);

  const patch: Record<string, unknown> = {};

  const name = optString(input.name, "name", 1, 120);
  if (name !== undefined) patch.name = name;

  if (input.phone === null) patch.phone = null;
  else {
    const phone = optString(input.phone, "phone", 0, 20);
    if (phone !== undefined) patch.phone = phone;
  }

  const countryCode = optString(input.countryCode, "countryCode", 2, 2);
  if (countryCode !== undefined) patch.countryCode = countryCode.toUpperCase();

  const language = optEnum(input.language, "language", ["en", "ne"] as const);
  if (language !== undefined) patch.language = language;

  if (input.nickname === null) patch.nickname = null;
  else if (input.nickname !== undefined) {
    const nickname = reqString(input.nickname, "nickname", 2, 40);
    if (!/^[\p{L}\p{N} ._-]+$/u.test(nickname)) {
      throw conflict("VALIDATION_ERROR", "Check the request and try again.", {
        formErrors: [],
        fieldErrors: {
          nickname: ["Use letters, numbers, spaces, dot, dash or underscore"],
        },
      });
    }
    const taken = await ctx.db
      .query("users")
      .withIndex("by_nickname", (q) => q.eq("nickname", nickname))
      .unique();
    if (taken && taken.id !== current.id) {
      throw conflict("DUPLICATE", "That value is already in use.", { fields: ["nickname"] });
    }
    patch.nickname = nickname;
  }

  const optIn = optBoolean(input.leaderboardOptIn, "leaderboardOptIn");
  if (optIn !== undefined) patch.leaderboardOptIn = optIn;

  if (Object.keys(patch).length === 0) {
    throw conflict("VALIDATION_ERROR", "Provide at least one field to update");
  }

  await ctx.db.patch(current._id, patch);
  const updated = await ctx.db.get(current._id);
  return ok({ data: publicUser(updated ?? current) });
};

/** DELETE /me */
export const removeMe: MutationHandler = async ({ ctx, user }) => {
  const current = requireUser(user);

  const gems = await ctx.db
    .query("gems")
    .withIndex("by_submitter_createdAt", (q) => q.eq("submittedBy", current.id))
    .collect();

  for (const gem of gems) {
    const photos = await ctx.db
      .query("gemPhotos")
      .withIndex("by_gemId", (q) => q.eq("gemId", gem.id))
      .collect();
    for (const photo of photos) await ctx.db.delete(photo._id);

    const events = await ctx.db
      .query("gemStatusEvents")
      .withIndex("by_gem_createdAt", (q) => q.eq("gemId", gem.id))
      .collect();
    for (const event of events) await ctx.db.delete(event._id);

    await ctx.db.delete(gem._id);
  }

  const tokens = await ctx.db
    .query("deviceTokens")
    .withIndex("by_userId", (q) => q.eq("userId", current.id))
    .collect();
  for (const token of tokens) await ctx.db.delete(token._id);

  const suffix = `${current.id}-${now()}`;
  await ctx.db.patch(current._id, {
    name: "Deleted traveller",
    email: `deleted+${current.id}@deleted.invalid`,
    emailLower: `deleted+${current.id}@deleted.invalid`,
    firebaseUid: `deleted-${suffix}`,
    phone: null,
    nickname: null,
    leaderboardOptIn: false,
    deletedAt: now(),
  });

  return noContent();
};

/** GET /me/export */
export const exportMe: QueryHandler = async ({ ctx, user }) => {
  const current = requireUser(user);

  const bookings = await ctx.db
    .query("bookings")
    .withIndex("by_user_createdAt", (q) => q.eq("userId", current.id))
    .collect();

  const bookingViews = [];
  for (const booking of bookings) {
    const items = await ctx.db
      .query("bookingItems")
      .withIndex("by_bookingId", (q) => q.eq("bookingId", booking.id))
      .collect();

    const itemViews = [];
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
      const tickets = await ctx.db
        .query("tickets")
        .withIndex("by_bookingItemId", (q) => q.eq("bookingItemId", item.id))
        .collect();

      itemViews.push({
        ...item,
        ticketType: ticketType ? { ...ticketType, site } : null,
        tickets: tickets.map((ticket) => ({
          ...ticket,
          usedAt: iso(ticket.usedAt),
          validForDate: iso(ticket.validForDate),
          createdAt: iso(ticket.createdAt),
        })),
      });
    }

    const payments = await ctx.db
      .query("payments")
      .withIndex("by_booking_createdAt", (q) => q.eq("bookingId", booking.id))
      .collect();

    bookingViews.push({
      ...booking,
      visitDate: iso(booking.visitDate),
      holdExpiresAt: iso(booking.holdExpiresAt),
      createdAt: iso(booking.createdAt),
      items: itemViews,
      payments: payments.map((payment) => ({
        ...payment,
        createdAt: iso(payment.createdAt),
        updatedAt: iso(payment.updatedAt),
      })),
    });
  }

  const visits = await ctx.db
    .query("visits")
    .withIndex("by_user_visitedAt", (q) => q.eq("userId", current.id))
    .collect();
  const visitViews = [];
  for (const visit of visits) {
    const site = await ctx.db
      .query("sites")
      .withIndex("by_legacyId", (q) => q.eq("id", visit.siteId))
      .unique();
    visitViews.push({ ...visit, visitedAt: iso(visit.visitedAt), site });
  }

  const xpEvents = await ctx.db
    .query("xpEvents")
    .withIndex("by_user_createdAt", (q) => q.eq("userId", current.id))
    .collect();

  const gems = await ctx.db
    .query("gems")
    .withIndex("by_submitter_createdAt", (q) => q.eq("submittedBy", current.id))
    .collect();
  const gemViews = [];
  for (const gem of gems) {
    const photos = await ctx.db
      .query("gemPhotos")
      .withIndex("by_gemId", (q) => q.eq("gemId", gem.id))
      .collect();
    gemViews.push({ ...gem, photos });
  }

  const badges = await ctx.db
    .query("userBadges")
    .withIndex("by_user_earnedAt", (q) => q.eq("userId", current.id))
    .collect();
  const badgeViews = [];
  for (const entry of badges) {
    const badge = await ctx.db
      .query("badges")
      .withIndex("by_legacyId", (q) => q.eq("id", entry.badgeId))
      .unique();
    badgeViews.push({ ...entry, badge });
  }

  const { firebaseUid: _firebaseUid, emailLower: _emailLower, ...safe } = current as Record<
    string,
    unknown
  > & typeof current;
  return ok({
    data: {
      ...safe,
      createdAt: iso(safe.createdAt),
      deletedAt: iso(safe.deletedAt),
      bookings: bookingViews,
      visits: visitViews,
      xpEvents: xpEvents.map((event) => ({
        ...event,
        createdAt: iso(event.createdAt),
      })),
      submittedGems: gemViews,
      userBadges: badgeViews,
    },
  });
};

/** POST /me/device-tokens is implemented in auth.ts and re-exported for clarity. */
export { addDeviceToken } from "./auth";
