import { notFound, ok } from "../lib/errors";
import { requireRole, requireUser } from "../lib/auth";
import { localized } from "../lib/i18n";
import { languageFrom } from "../lib/i18n";
import { iso, now, startOfUtcDay } from "../lib/time";
import { nextId } from "../lib/ids";
import { awardXp } from "../lib/xp";
import { writeAudit } from "../lib/audit";
import { asObject, assertKeys, qString, reqString } from "../lib/validate";
import { hmacSha256Hex, timingSafeEqualHex } from "../lib/crypto";
import type { MutationHandler, QueryHandler } from "./types";

function qrSecret(): string {
  return (
    (globalThis as { process?: { env?: Record<string, string | undefined> } }).process?.env
      ?.QR_HMAC_SECRET ?? ""
  );
}

export function signQrToken(token: string): string {
  const secret = qrSecret();
  if (!secret) return token;
  return `NH1.${token}.${hmacSha256Hex(secret, token)}`;
}

export async function verifyQrToken(value: string): Promise<string | null> {
  const token = value.trim();
  const secret = qrSecret();
  if (!secret) return /^[a-f0-9]{64}$/i.test(token) ? token.toLowerCase() : null;
  const [prefix, raw, signature] = token.split(".");
  if (prefix !== "NH1" || !raw || !signature) return null;
  const expected = hmacSha256Hex(secret, raw);
  return timingSafeEqualHex(signature.toLowerCase(), expected) ? raw : null;
}

async function ticketView(ctx: Parameters<QueryHandler>[0]["ctx"], ticket: any, lang: "en" | "ne") {
  const bookingItem = await ctx.db
    .query("bookingItems")
    .withIndex("by_legacyId", (q) => q.eq("id", ticket.bookingItemId))
    .unique();
  const ticketType = bookingItem
    ? await ctx.db
        .query("ticketTypes")
        .withIndex("by_legacyId", (q) => q.eq("id", bookingItem.ticketTypeId))
        .unique()
    : null;
  const site = ticketType
    ? await ctx.db
        .query("sites")
        .withIndex("by_legacyId", (q) => q.eq("id", ticketType.siteId))
        .unique()
    : null;
  const booking = bookingItem
    ? await ctx.db
        .query("bookings")
        .withIndex("by_legacyId", (q) => q.eq("id", bookingItem.bookingId))
        .unique()
    : null;
  const photo = site
    ? await ctx.db
        .query("sitePhotos")
        .withIndex("by_site_sort", (q) => q.eq("siteId", site.id))
        .first()
    : null;

  return {
    id: ticket.id,
    qrToken: ticket.qrToken,
    qrPayload: signQrToken(ticket.qrToken),
    status: ticket.status,
    validForDate: iso(ticket.validForDate),
    usedAt: iso(ticket.usedAt),
    ticketTypeName: ticketType?.name ?? "",
    bookingId: booking?.id ?? null,
    bookingStatus: booking?.status ?? null,
    visitDate: iso(booking?.visitDate),
    site: site
      ? {
          id: site.id,
          name: localized(lang, site.name, site.nameNe),
          nameNe: site.nameNe,
          address: site.address,
          photoUrl: photo?.url ?? null,
          latitude: site.latitude,
          longitude: site.longitude,
        }
      : null,
  };
}

/** GET /tickets/:id */
export const ticketDetail: QueryHandler = async ({ ctx, user, params, headers }) => {
  const current = requireUser(user);
  const ticket = await ctx.db
    .query("tickets")
    .withIndex("by_legacyId", (q) => q.eq("id", Number(params.id)))
    .unique();
  if (!ticket) throw notFound("TICKET_NOT_FOUND", "That ticket was not found.");

  const bookingItem = await ctx.db
    .query("bookingItems")
    .withIndex("by_legacyId", (q) => q.eq("id", ticket.bookingItemId))
    .unique();
  const booking = bookingItem
    ? await ctx.db
        .query("bookings")
        .withIndex("by_legacyId", (q) => q.eq("id", bookingItem.bookingId))
        .unique()
    : null;
  if (!booking || booking.userId !== current.id) {
    throw notFound("TICKET_NOT_FOUND", "That ticket was not found.");
  }
  return ok({ data: await ticketView(ctx, ticket, languageFrom(headers)) });
};

export interface ScanOutcome {
  result:
    | "valid"
    | "invalid"
    | "already_used"
    | "wrong_site"
    | "expired"
    | "not_yet_valid"
    | "cancelled"
    | "not_paid";
  message: string;
  ticket: unknown;
  xp: unknown;
}

/** POST /tickets/scan */
export const scanTicket: MutationHandler = async ({ ctx, user, body }) => {
  const operator = requireRole(user, "operator");
  const input = asObject(body);
  assertKeys(input, ["qrToken"]);
  const raw = reqString(input.qrToken, "qrToken", 8, 512);

  const token = await verifyQrToken(raw);
  if (!token) return ok({ data: no("invalid", "This is not a Nepal Heritage ticket.") });

  const ticket = await ctx.db
    .query("tickets")
    .withIndex("by_qrToken", (q) => q.eq("qrToken", token))
    .unique();
  if (!ticket) return ok({ data: no("invalid", "This is not a Nepal Heritage ticket.") });

  const item = await ctx.db
    .query("bookingItems")
    .withIndex("by_legacyId", (q) => q.eq("id", ticket.bookingItemId))
    .unique();
  if (!item) return ok({ data: no("invalid", "This is not a Nepal Heritage ticket.") });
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
  const booking = await ctx.db
    .query("bookings")
    .withIndex("by_legacyId", (q) => q.eq("id", item.bookingId))
    .unique();
  if (!site || !booking) return ok({ data: no("invalid", "This is not a Nepal Heritage ticket.") });

  const view = await scanView(ctx, ticket, item.bookingId, booking.userId, site, ticketType);

  if (operator.role !== "admin") {
    const owns = await ctx.db
      .query("operatorSites")
      .withIndex("by_user_site", (q) =>
        q.eq("userId", operator.id).eq("siteId", site.id),
      )
      .unique();
    if (!owns) {
      return ok({
        data: {
          result: "wrong_site",
          message: `This ticket is for ${site.name}, not a site you manage.`,
          ticket: view,
          xp: null,
        } satisfies ScanOutcome,
      });
    }
  }

  if (booking.status === "refunded") {
    return ok({ data: { result: "cancelled", message: "This booking was refunded.", ticket: view, xp: null } });
  }
  if (booking.status === "cancelled" || booking.status === "expired") {
    return ok({ data: { result: "cancelled", message: "This booking is no longer valid.", ticket: view, xp: null } });
  }
  if (booking.status !== "paid") {
    return ok({ data: { result: "not_paid", message: "This ticket has not been paid for.", ticket: view, xp: null } });
  }
  if (ticket.status === "cancelled") {
    return ok({ data: { result: "cancelled", message: "This ticket was cancelled.", ticket: view, xp: null } });
  }
  if (ticket.status === "used") {
    return ok({ data: { result: "already_used", message: "This ticket has already been scanned.", ticket: view, xp: null } });
  }

  const today = startOfUtcDay();
  if (ticket.validForDate < today || ticket.status === "expired") {
    if (ticket.status === "valid") await ctx.db.patch(ticket._id, { status: "expired" });
    return ok({ data: { result: "expired", message: "This ticket is past its visit date.", ticket: view, xp: null } });
  }
  if (ticket.validForDate > today) {
    return ok({ data: { result: "not_yet_valid", message: "This ticket is for a future visit date.", ticket: view, xp: null } });
  }

  const scannedAt = now();
  await ctx.db.patch(ticket._id, {
    status: "used",
    usedAt: scannedAt,
    scannedBy: operator.id,
  });

  await ctx.db.insert("visits", {
    id: await nextId(ctx),
    userId: booking.userId,
    siteId: site.id,
    ticketId: ticket.id,
    visitedAt: scannedAt,
  });

  const xp = await awardXp(ctx, {
    userId: booking.userId,
    type: "site_visit",
    sourceId: ticket.id,
  });

  await writeAudit(ctx, {
    actorId: operator.id,
    action: "ticket.scan",
    targetType: "ticket",
    targetId: ticket.id,
    details: { result: "valid", siteId: site.id, points: xp.points },
  });

  const used = { ...ticket, status: "used" as const, usedAt: scannedAt };
  return ok({
    data: {
      result: "valid",
      message: "Valid ticket. Welcome in.",
      ticket: await scanView(ctx, used, item.bookingId, booking.userId, site, ticketType),
      xp,
    } satisfies ScanOutcome,
  });
};

function no(result: ScanOutcome["result"], message: string): ScanOutcome {
  return { result, message, ticket: null, xp: null };
}

async function scanView(
  ctx: Parameters<QueryHandler>[0]["ctx"],
  ticket: any,
  bookingId: number,
  userId: number,
  site: any,
  ticketType: any,
) {
  const visitor = await ctx.db
    .query("users")
    .withIndex("by_legacyId", (q) => q.eq("id", userId))
    .unique();
  return {
    id: ticket.id,
    status: ticket.status,
    validForDate: iso(ticket.validForDate),
    usedAt: iso(ticket.usedAt),
    visitorName: visitor?.nickname ?? visitor?.name ?? "",
    site: { id: site.id, name: site.name, nameNe: site.nameNe },
    ticketTypeName: ticketType?.name ?? "",
    bookingId,
  };
}

void qString;
