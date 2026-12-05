import { internalMutation, internalQuery } from "../_generated/server";
import { apiArgs } from "../lib/args";
import {
  fail,
  isRecord,
  ok,
  paged,
  raw,
  readNumber,
  validationError,
} from "../lib/api";
import { requireUser } from "../lib/auth";
import { bookingView } from "../lib/bookingView";
import {
  MAX_ADVANCE_DAYS,
  HOLD_MINUTES,
  parsePagination,
  ticketCategoryFor,
} from "../lib/constants";
import { nextId } from "../lib/ids";
import { parseDateOnly, utcMidnight } from "../lib/time";

function validIdempotencyKey(key: string | null): string | null {
  if (!key) return null;
  return /^[A-Za-z0-9_.:-]{8,64}$/.test(key) ? key : null;
}

export const create = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const user = auth.user;
    const input = isRecord(args.body) ? args.body : {};

    const idempotencyKey = validIdempotencyKey(args.idempotencyKey);
    if (args.idempotencyKey && !idempotencyKey) {
      return fail(
        400,
        "INVALID_IDEMPOTENCY_KEY",
        "Use 8 to 64 letters, numbers, dots, colons, dashes or underscores.",
      );
    }
    if (idempotencyKey) {
      const existing = await ctx.db
        .query("bookings")
        .withIndex("by_idempotency", (q) =>
          q.eq("idempotencyKey", idempotencyKey),
        )
        .unique();
      if (existing) {
        if (existing.userId !== user.id) {
          return fail(
            409,
            "IDEMPOTENCY_KEY_REUSED",
            "That request key is already in use.",
          );
        }
        return raw(
          { data: await bookingView(ctx, existing, args.lang), reused: true },
          200,
        );
      }
    }

    const visitDateMs = parseDateOnly(input.visitDate);
    if (visitDateMs == null) {
      return fail(400, "INVALID_VISIT_DATE", "Use YYYY-MM-DD for the visit date.");
    }
    const today = utcMidnight(Date.now());
    if (visitDateMs < today) {
      return fail(400, "VISIT_DATE_IN_PAST", "Choose today or a future date.");
    }
    if (visitDateMs > today + MAX_ADVANCE_DAYS * 86_400_000) {
      return fail(
        400,
        "VISIT_DATE_TOO_FAR",
        `Bookings open ${MAX_ADVANCE_DAYS} days in advance.`,
      );
    }

    const rawItems = Array.isArray(input.items) ? input.items : [];
    if (rawItems.length < 1 || rawItems.length > 4) {
      return validationError("Choose one to four ticket types.", {
        items: ["Choose one to four ticket types."],
      });
    }
    const items: Array<{ ticketTypeId: number; quantity: number }> = [];
    const seen = new Set<number>();
    for (const raw of rawItems) {
      const row = isRecord(raw) ? raw : {};
      const ticketTypeId = readNumber(row.ticketTypeId);
      const quantity = readNumber(row.quantity);
      if (
        !ticketTypeId ||
        !Number.isInteger(ticketTypeId) ||
        !quantity ||
        !Number.isInteger(quantity) ||
        quantity < 1 ||
        quantity > 10
      ) {
        return validationError("Check the ticket quantities.");
      }
      if (seen.has(ticketTypeId)) {
        return validationError("Each ticket type can only appear once.");
      }
      seen.add(ticketTypeId);
      items.push({ ticketTypeId, quantity });
    }

    const category = ticketCategoryFor(user.countryCode);
    const tickets = [];
    for (const item of items) {
      const ticket = await ctx.db
        .query("ticketTypes")
        .withIndex("by_numeric_id", (q) => q.eq("id", item.ticketTypeId))
        .unique();
      if (!ticket || !ticket.active) {
        return fail(
          404,
          "TICKET_TYPE_NOT_FOUND",
          "That ticket type is not available.",
        );
      }
      const site = await ctx.db
        .query("sites")
        .withIndex("by_numeric_id", (q) => q.eq("id", ticket.siteId))
        .unique();
      if (!site || !site.active) {
        return fail(
          404,
          "TICKET_TYPE_NOT_FOUND",
          "That ticket type is not available.",
        );
      }
      if (ticket.category !== category) {
        return fail(
          400,
          "WRONG_TICKET_CATEGORY",
          "That ticket price is not available for your country.",
        );
      }
      tickets.push({ item, ticket });
    }

    const siteIds = new Set(tickets.map((row) => row.ticket.siteId));
    if (siteIds.size !== 1) {
      return fail(
        400,
        "MULTIPLE_SITES",
        "Book tickets for one heritage site at a time.",
      );
    }

    // Capacity check across paid and still-held bookings.
    const allBookings = await ctx.db.query("bookings").collect();
    for (const row of tickets) {
      if (row.ticket.dailyCapacity == null) continue;
      let used = 0;
      for (const booking of allBookings) {
        if (utcMidnight(booking.visitDate) !== visitDateMs) continue;
        if (
          booking.status !== "paid" &&
          !(booking.status === "pending" && booking.holdExpiresAt > Date.now())
        ) {
          continue;
        }
        const bookingItems = await ctx.db
          .query("bookingItems")
          .withIndex("by_booking", (q) => q.eq("bookingId", booking.id))
          .collect();
        used += bookingItems
          .filter((item) => item.ticketTypeId === row.item.ticketTypeId)
          .reduce((sum, item) => sum + item.quantity, 0);
      }
      const remaining = row.ticket.dailyCapacity - used;
      if (row.item.quantity > remaining) {
        return fail(
          409,
          "TICKETS_UNAVAILABLE",
          "Not enough tickets are left for that date.",
          { ticketTypeId: row.item.ticketTypeId, remaining: Math.max(0, remaining) },
        );
      }
    }

    const totalNpr = tickets.reduce(
      (sum, row) => sum + row.ticket.priceNpr * row.item.quantity,
      0,
    );
    const bookingId = await nextId(ctx, "bookings");
    const now = Date.now();
    await ctx.db.insert("bookings", {
      id: bookingId,
      userId: user.id,
      status: "pending",
      visitDate: visitDateMs,
      totalNpr,
      holdExpiresAt: now + HOLD_MINUTES * 60_000,
      idempotencyKey: idempotencyKey ?? undefined,
      createdAt: now,
    });
    for (const row of tickets) {
      await ctx.db.insert("bookingItems", {
        id: await nextId(ctx, "bookingItems"),
        bookingId,
        ticketTypeId: row.item.ticketTypeId,
        quantity: row.item.quantity,
        unitPriceNpr: row.ticket.priceNpr,
        createdAt: now,
      });
    }
    const booking = (await ctx.db
      .query("bookings")
      .withIndex("by_numeric_id", (q) => q.eq("id", bookingId))
      .unique())!;
    return raw(
      { data: await bookingView(ctx, booking, args.lang), reused: false },
      201,
    );
  },
});

export const mine = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const pagination = parsePagination(query);
    const rows = await ctx.db
      .query("bookings")
      .withIndex("by_user", (q) => q.eq("userId", auth.user.id))
      .collect();
    rows.sort((a, b) => b.createdAt - a.createdAt);
    const total = rows.length;
    const page = rows.slice(pagination.skip, pagination.skip + pagination.take);
    return paged(
      await Promise.all(page.map((row) => bookingView(ctx, row, args.lang))),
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
    const booking = await ctx.db
      .query("bookings")
      .withIndex("by_numeric_id", (q) => q.eq("id", id))
      .unique();
    if (!booking || booking.userId !== auth.user.id) {
      return fail(404, "BOOKING_NOT_FOUND", "That booking was not found.");
    }
    return ok(await bookingView(ctx, booking, args.lang));
  },
});

export const cancel = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const id = Number((isRecord(args.query) ? args.query.id : undefined) ?? 0);
    const booking = await ctx.db
      .query("bookings")
      .withIndex("by_numeric_id", (q) => q.eq("id", id))
      .unique();
    if (!booking || booking.userId !== auth.user.id) {
      return fail(404, "BOOKING_NOT_FOUND", "That booking was not found.");
    }
    if (booking.status === "cancelled") {
      return ok(await bookingView(ctx, booking, args.lang));
    }
    if (booking.status !== "pending") {
      return fail(
        409,
        "BOOKING_NOT_CANCELLABLE",
        "Only an unpaid booking can be cancelled. Contact support for a refund.",
      );
    }
    await ctx.db.patch(booking._id, { status: "cancelled" });
    const payments = await ctx.db
      .query("payments")
      .withIndex("by_booking", (q) => q.eq("bookingId", booking.id))
      .collect();
    for (const payment of payments) {
      if (payment.status === "initiated") {
        await ctx.db.patch(payment._id, { status: "failed", updatedAt: Date.now() });
      }
    }
    return ok(await bookingView(ctx, (await ctx.db.get(booking._id))!, args.lang));
  },
});

/** Called by the cron every minute. */
export const expireStale = internalMutation({
  args: {},
  handler: async (ctx) => {
    const pending = await ctx.db
      .query("bookings")
      .withIndex("by_status_hold", (q) =>
        q.eq("status", "pending").lt("holdExpiresAt", Date.now()),
      )
      .collect();
    for (const booking of pending) {
      await ctx.db.patch(booking._id, { status: "expired" });
      // An abandoned checkout must not stay "initiated" forever: a late
      // gateway callback could otherwise confirm an expired hold.
      const payments = await ctx.db
        .query("payments")
        .withIndex("by_booking", (q) => q.eq("bookingId", booking.id))
        .collect();
      for (const payment of payments) {
        if (payment.status === "initiated") {
          await ctx.db.patch(payment._id, {
            status: "failed",
            updatedAt: Date.now(),
          });
        }
      }
    }
    return pending.length;
  },
});
