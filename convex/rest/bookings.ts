import { badRequest, conflict, notFound, ok, created } from "../lib/errors";
import { requireUser } from "../lib/auth";
import { localized } from "../lib/i18n";
import { paginated, parsePagination } from "../lib/pagination";
import { iso, now, parseDateOnly, startOfUtcDay } from "../lib/time";
import { nextId } from "../lib/ids";
import { asObject, assertKeys, reqArray, reqInt, reqString } from "../lib/validate";
import { ticketCategoryFor } from "../lib/constants";
import { intEnv } from "../lib/env";
import { languageFrom } from "../lib/i18n";
import type { BookingDoc } from "../lib/documents";
import type { MutationCtx, QueryCtx } from "../_generated/server";
import type { MutationHandler, QueryHandler } from "./types";

const MAX_ADVANCE_DAYS = 90;
const HOLD_MINUTES = intEnv("HOLD_MINUTES", 15);
const IDEMPOTENCY_KEY_PATTERN = /^[A-Za-z0-9_.:-]{8,64}$/;

export async function bookingView(ctx: QueryCtx, booking: BookingDoc, lang: "en" | "ne") {
  const items = await ctx.db
    .query("bookingItems")
    .withIndex("by_bookingId", (q) => q.eq("bookingId", booking.id))
    .collect();
  items.sort((a, b) => a.id - b.id);

  // The legacy API exposes the first item's site as a top-level convenience.
  let siteView: {
    id: number;
    name: string;
    nameNe: string | null;
    photoUrl: string | null;
    latitude: number;
    longitude: number;
  } | null = null;

  const itemViews = [];
  for (const [index, item] of items.entries()) {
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
    tickets.sort((a, b) => a.id - b.id);

    if (index === 0 && site) {
      const photo = await ctx.db
        .query("sitePhotos")
        .withIndex("by_site_sort", (q) => q.eq("siteId", site.id))
        .first();
      siteView = {
        id: site.id,
        name: localized(lang, site.name, site.nameNe),
        nameNe: site.nameNe,
        photoUrl: photo?.url ?? null,
        latitude: site.latitude,
        longitude: site.longitude,
      };
    }

    itemViews.push({
      id: item.id,
      ticketTypeId: item.ticketTypeId,
      name: ticketType?.name ?? "",
      category: ticketType?.category ?? "foreign",
      quantity: item.quantity,
      unitPriceNpr: item.unitPriceNpr,
      lineTotalNpr: item.unitPriceNpr * item.quantity,
      tickets: tickets.map((ticket) => ({
        id: ticket.id,
        status: ticket.status,
        validForDate: iso(ticket.validForDate),
        usedAt: iso(ticket.usedAt),
      })),
    });
  }

  const payments = await ctx.db
    .query("payments")
    .withIndex("by_booking_createdAt", (q) => q.eq("bookingId", booking.id))
    .order("desc")
    .collect();

  return {
    id: booking.id,
    status: booking.status,
    visitDate: iso(booking.visitDate),
    totalNpr: booking.totalNpr,
    holdExpiresAt: iso(booking.holdExpiresAt),
    createdAt: iso(booking.createdAt),
    site: siteView,
    items: itemViews,
    payments: payments.map((payment) => ({
      id: payment.id,
      gateway: payment.gateway,
      status: payment.status,
      amountNpr: payment.amountNpr,
      gatewayTxnId: payment.gatewayTxnId,
      createdAt: iso(payment.createdAt),
    })),
  };
}

/**
 * Quantity already sold for one ticket type on one date. Pending holds count
 * until they expire, exactly like the Postgres query in the Express service.
 */
async function capacityUsed(
  ctx: MutationCtx,
  ticketTypeId: number,
  visitDate: number,
): Promise<number> {
  const items = await ctx.db
    .query("bookingItems")
    .withIndex("by_ticketTypeId", (q) => q.eq("ticketTypeId", ticketTypeId))
    .collect();

  const current = now();
  let used = 0;
  for (const item of items) {
    const booking = await ctx.db
      .query("bookings")
      .withIndex("by_legacyId", (q) => q.eq("id", item.bookingId))
      .unique();
    if (!booking || booking.visitDate !== visitDate) continue;
    if (
      booking.status === "paid" ||
      (booking.status === "pending" && booking.holdExpiresAt > current)
    ) {
      used += item.quantity;
    }
  }
  return used;
}

function readIdempotencyKey(headers: Record<string, string>): string | undefined {
  const raw = headers["idempotency-key"];
  if (!raw) return undefined;
  const key = raw.trim();
  if (!IDEMPOTENCY_KEY_PATTERN.test(key)) {
    throw badRequest(
      "INVALID_IDEMPOTENCY_KEY",
      "The Idempotency-Key must be 8 to 64 letters, digits, dots, colons, dashes or underscores.",
    );
  }
  return key;
}

/** POST /bookings */
export const createBooking: MutationHandler = async ({ ctx, user, body, headers }) => {
  const current = requireUser(user);
  const lang = languageFrom(headers);
  const idempotencyKey = readIdempotencyKey(headers);

  if (idempotencyKey) {
    const existing = await ctx.db
      .query("bookings")
      .withIndex("by_legacyIdempotencyKey", (q) => q.eq("idempotencyKey", idempotencyKey))
      .first();
    if (existing) {
      if (existing.userId !== current.id) {
        throw conflict("IDEMPOTENCY_KEY_REUSED", "That request key is already in use.");
      }
      return ok({ data: await bookingView(ctx, existing, lang), reused: true });
    }
  }

  const input = asObject(body);
  assertKeys(input, ["visitDate", "items"]);

  const visitDateStr = reqString(input.visitDate, "visitDate", 10, 10);
  const visitDate = parseDateOnly(visitDateStr);
  if (visitDate === null) {
    throw badRequest("INVALID_VISIT_DATE", "Use YYYY-MM-DD for the visit date.");
  }

  const today = startOfUtcDay();
  if (visitDate < today) {
    throw badRequest("VISIT_DATE_IN_PAST", "Choose today or a future date.");
  }
  if (visitDate > today + MAX_ADVANCE_DAYS * 86_400_000) {
    throw badRequest(
      "VISIT_DATE_TOO_FAR",
      `Bookings open ${MAX_ADVANCE_DAYS} days in advance.`,
    );
  }

  const items = reqArray(input.items, "items", 1, 4);
  const parsed = items.map((raw, index) => {
    const item = asObject(raw, `items.${index}`);
    assertKeys(item, ["ticketTypeId", "quantity"], `items.${index}`);
    const ticketTypeId = reqInt(item.ticketTypeId, `items.${index}.ticketTypeId`, 1);
    const quantity = reqInt(item.quantity, `items.${index}.quantity`, 1, 10);
    return { ticketTypeId, quantity };
  });

  const seen = new Set<number>();
  for (const item of parsed) {
    if (seen.has(item.ticketTypeId)) {
      throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
        formErrors: [],
        fieldErrors: { items: ["Each ticket type may appear only once."] },
      });
    }
    seen.add(item.ticketTypeId);
  }

  const category = ticketCategoryFor(current.countryCode);
  const ticketTypes = [];
  for (const item of parsed) {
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
    if (!ticketType || !ticketType.active || !site || !site.active) {
      throw notFound("TICKET_TYPE_NOT_FOUND", "That ticket type is not available.");
    }
    if (ticketType.category !== category) {
      throw badRequest(
        "WRONG_TICKET_CATEGORY",
        "That ticket price is not available for your country.",
      );
    }
    ticketTypes.push({ item, ticketType, site });
  }

  const siteIds = new Set(ticketTypes.map(({ site }) => site.id));
  if (siteIds.size !== 1) {
    throw badRequest("MULTIPLE_SITES", "Book tickets for one heritage site at a time.");
  }

  let totalNpr = 0;
  for (const { item, ticketType } of ticketTypes) {
    totalNpr += ticketType.priceNpr * item.quantity;
  }

  // Check capacity in ticket-type id order, like the row locks in Postgres.
  const ordered = [...ticketTypes].sort(
    (a, b) => a.ticketType.id - b.ticketType.id,
  );
  for (const { item, ticketType } of ordered) {
    if (ticketType.dailyCapacity === null) continue;
    const used = await capacityUsed(ctx, ticketType.id, visitDate);
    const remaining = ticketType.dailyCapacity - used;
    if (item.quantity > remaining) {
      throw conflict("TICKETS_UNAVAILABLE", "Not enough tickets are left for that date.", {
        ticketTypeId: ticketType.id,
        remaining: Math.max(0, remaining),
      });
    }
  }

  const id = await nextId(ctx);
  const createdAt = now();
  const holdExpiresAt = createdAt + HOLD_MINUTES * 60_000;
  const bookingDoc = await ctx.db.insert("bookings", {
    id,
    userId: current.id,
    status: "pending",
    visitDate,
    totalNpr,
    holdExpiresAt,
    idempotencyKey: idempotencyKey ?? null,
    createdAt,
  });

  for (const { item, ticketType } of ticketTypes) {
    const bookingItemId = await nextId(ctx);
    await ctx.db.insert("bookingItems", {
      id: bookingItemId,
      bookingId: id,
      ticketTypeId: ticketType.id,
      quantity: item.quantity,
      unitPriceNpr: ticketType.priceNpr,
      createdAt: now(),
    });
  }

  const booking = await ctx.db.get(bookingDoc);
  if (!booking) throw new Error("Booking creation failed");
  return created({ data: await bookingView(ctx, booking, lang), reused: false });
};

/** GET /me/bookings */
export const myBookings: QueryHandler = async ({ ctx, user, query, headers }) => {
  const current = requireUser(user);
  const lang = languageFrom(headers);
  const pagination = parsePagination(query);
  const bookings = await ctx.db
    .query("bookings")
    .withIndex("by_user_createdAt", (q) => q.eq("userId", current.id))
    .order("desc")
    .collect();
  const page = bookings.slice(pagination.skip, pagination.skip + pagination.take);
  const data = [];
  for (const booking of page) data.push(await bookingView(ctx, booking, lang));
  return ok(paginated(data, pagination, bookings.length));
};

/** GET /bookings/:id */
export const bookingDetail: QueryHandler = async ({ ctx, user, params, headers }) => {
  const current = requireUser(user);
  const lang = languageFrom(headers);
  const id = Number(params.id);
  const booking = await ctx.db
    .query("bookings")
    .withIndex("by_legacyId", (q) => q.eq("id", id))
    .unique();
  if (!booking || booking.userId !== current.id) {
    throw notFound("BOOKING_NOT_FOUND", "That booking was not found.");
  }
  return ok({ data: await bookingView(ctx, booking, lang) });
};

/** POST /bookings/:id/cancel */
export const cancelBooking: MutationHandler = async ({ ctx, user, params, headers }) => {
  const current = requireUser(user);
  const lang = languageFrom(headers);
  const id = Number(params.id);
  const booking = await ctx.db
    .query("bookings")
    .withIndex("by_legacyId", (q) => q.eq("id", id))
    .unique();
  if (!booking || booking.userId !== current.id) {
    throw notFound("BOOKING_NOT_FOUND", "That booking was not found.");
  }

  // Cancelling an already-cancelled booking is a no-op that still returns it.
  if (booking.status === "cancelled") {
    return ok({ data: await bookingView(ctx, booking, lang) });
  }
  if (booking.status !== "pending") {
    throw conflict(
      "BOOKING_NOT_CANCELLABLE",
      "Only an unpaid booking can be cancelled. Contact support for a refund.",
    );
  }

  await ctx.db.patch(booking._id, { status: "cancelled" });

  const payments = await ctx.db
    .query("payments")
    .withIndex("by_booking_createdAt", (q) => q.eq("bookingId", booking.id))
    .collect();
  for (const payment of payments) {
    if (payment.status === "initiated") {
      await ctx.db.patch(payment._id, { status: "failed", updatedAt: now() });
    }
  }

  const updated = (await ctx.db.get(booking._id)) ?? booking;
  return ok({ data: await bookingView(ctx, updated, lang) });
};
