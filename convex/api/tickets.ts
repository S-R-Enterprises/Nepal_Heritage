import { internalMutation, internalQuery } from "../_generated/server";
import { apiArgs } from "../lib/args";
import { fail, isRecord, ok, readString } from "../lib/api";
import { displayName, requireRole, requireUser, type Ctx } from "../lib/auth";
import { writeAudit } from "../lib/audit";
import { localized } from "../lib/i18n";
import { nextId } from "../lib/ids";
import { iso, dateOnly, utcMidnight } from "../lib/time";
import { awardXp } from "../lib/xp";
import type { Doc } from "../_generated/dataModel";

async function ticketContext(ctx: Ctx, ticket: Doc<"tickets">) {
  const item = await ctx.db
    .query("bookingItems")
    .withIndex("by_numeric_id", (q) => q.eq("id", ticket.bookingItemId))
    .unique();
  if (!item) return null;
  const booking = await ctx.db
    .query("bookings")
    .withIndex("by_numeric_id", (q) => q.eq("id", item.bookingId))
    .unique();
  const ticketType = await ctx.db
    .query("ticketTypes")
    .withIndex("by_numeric_id", (q) => q.eq("id", item.ticketTypeId))
    .unique();
  const site = ticketType
    ? await ctx.db
        .query("sites")
        .withIndex("by_numeric_id", (q) => q.eq("id", ticketType.siteId))
        .unique()
    : null;
  if (!booking || !ticketType || !site) return null;
  return { item, booking, ticketType, site };
}

export const detail = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const id = Number((isRecord(args.query) ? args.query.id : undefined) ?? 0);
    const ticket = await ctx.db
      .query("tickets")
      .withIndex("by_numeric_id", (q) => q.eq("id", id))
      .unique();
    if (!ticket) {
      return fail(404, "TICKET_NOT_FOUND", "That ticket was not found.");
    }
    const context = await ticketContext(ctx, ticket);
    if (!context || context.booking.userId !== auth.user.id) {
      return fail(404, "TICKET_NOT_FOUND", "That ticket was not found.");
    }
    const photo = await ctx.db
      .query("sitePhotos")
      .withIndex("by_site", (q) => q.eq("siteId", context.site.id))
      .first();
    return ok({
      id: ticket.id,
      qrToken: ticket.qrToken,
      qrPayload: ticket.qrToken,
      status: ticket.status,
      validForDate: dateOnly(ticket.validForDate),
      usedAt: iso(ticket.usedAt),
      ticketTypeName: context.ticketType.name,
      bookingId: context.booking.id,
      bookingStatus: context.booking.status,
      visitDate: dateOnly(context.booking.visitDate),
      site: {
        id: context.site.id,
        name: localized(args.lang, context.site.name, context.site.nameNe),
        nameNe: context.site.nameNe ?? null,
        address: context.site.address ?? null,
        photoUrl: photo?.url ?? null,
        latitude: context.site.latitude,
        longitude: context.site.longitude,
      },
    });
  },
});

function normalizeToken(raw: string): string | null {
  let value = raw.trim();
  if (value.startsWith("NH1.")) {
    const parts = value.split(".");
    if (parts.length !== 3) return null;
    value = parts[1];
  }
  return /^[a-f0-9]{64}$/i.test(value) ? value.toLowerCase() : null;
}

export const scan = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "operator");
    if ("error" in auth) return auth.error;
    const operator = auth.user;
    const input = isRecord(args.body) ? args.body : {};
    const raw = readString(input.qrToken) ?? "";
    const token = normalizeToken(raw);
    if (!token) {
      return ok({
        result: "invalid",
        message: "This is not a Nepal Heritage ticket.",
        ticket: null,
        xp: null,
      });
    }

    const ticket = await ctx.db
      .query("tickets")
      .withIndex("by_qr", (q) => q.eq("qrToken", token))
      .unique();
    if (!ticket) {
      return ok({
        result: "invalid",
        message: "This is not a Nepal Heritage ticket.",
        ticket: null,
        xp: null,
      });
    }
    const context = await ticketContext(ctx, ticket);
    if (!context) {
      return ok({
        result: "invalid",
        message: "This is not a Nepal Heritage ticket.",
        ticket: null,
        xp: null,
      });
    }
    const visitor = await ctx.db
      .query("users")
      .withIndex("by_numeric_id", (q) => q.eq("id", context.booking.userId))
      .unique();
    const ticketView = () => ({
      id: ticket.id,
      status: ticket.status,
      validForDate: dateOnly(ticket.validForDate),
      usedAt: iso(ticket.usedAt),
      visitorName: visitor ? displayName(visitor) : "Traveller",
      site: {
        id: context.site.id,
        name: context.site.name,
        nameNe: context.site.nameNe ?? null,
      },
      ticketTypeName: context.ticketType.name,
      bookingId: context.booking.id,
    });
    const no = (result: string, message: string) =>
      ok({ result, message, ticket: ticketView(), xp: null });

    if (operator.role !== "admin") {
      const owns = await ctx.db
        .query("operatorSites")
        .withIndex("by_pair", (q) =>
          q.eq("userId", operator.id).eq("siteId", context.site.id),
        )
        .unique();
      if (!owns) {
        return no(
          "wrong_site",
          `This ticket is for ${context.site.name}, not a site you manage.`,
        );
      }
    }

    if (context.booking.status === "refunded") {
      return no("cancelled", "This booking was refunded.");
    }
    if (
      context.booking.status === "cancelled" ||
      context.booking.status === "expired"
    ) {
      return no("cancelled", "This booking is no longer valid.");
    }
    if (context.booking.status !== "paid") {
      return no("not_paid", "This ticket has not been paid for.");
    }
    if (ticket.status === "cancelled") {
      return no("cancelled", "This ticket was cancelled.");
    }
    if (ticket.status === "used") {
      return no("already_used", "This ticket has already been scanned.");
    }

    const today = utcMidnight(Date.now());
    if (ticket.validForDate < today || ticket.status === "expired") {
      if (ticket.status === "valid") {
        await ctx.db.patch(ticket._id, { status: "expired" });
      }
      return no("expired", "This ticket is past its visit date.");
    }
    if (ticket.validForDate > today) {
      return no("not_yet_valid", "This ticket is for a future visit date.");
    }

    const scannedAt = Date.now();
    await ctx.db.patch(ticket._id, {
      status: "used",
      usedAt: scannedAt,
      scannedBy: operator.id,
    });
    await ctx.db.insert("visits", {
      id: await nextId(ctx, "visits"),
      userId: context.booking.userId,
      siteId: context.site.id,
      ticketId: ticket.id,
      visitedAt: scannedAt,
    });
    const xp = visitor
      ? await awardXp(ctx, visitor, "site_visit", ticket.id)
      : null;
    await writeAudit(ctx, {
      actorId: operator.id,
      action: "ticket.scan",
      targetType: "ticket",
      targetId: ticket.id,
      details: {
        result: "valid",
        siteId: String(context.site.id),
        points: xp?.points ?? 0,
      },
    });

    return ok({
      result: "valid",
      message: "Valid ticket. Welcome in.",
      ticket: { ...ticketView(), status: "used", usedAt: iso(scannedAt) },
      xp,
    });
  },
});
