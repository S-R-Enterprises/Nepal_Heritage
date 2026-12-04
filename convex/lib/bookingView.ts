import type { Doc } from "../_generated/dataModel";
import type { Ctx } from "./auth";
import { localized, type Lang } from "./i18n";
import { dateOnly, iso } from "./time";

export async function bookingView(
  ctx: Ctx,
  booking: Doc<"bookings">,
  lang: Lang = "en",
) {
  const items = await ctx.db
    .query("bookingItems")
    .withIndex("by_booking", (q) => q.eq("bookingId", booking.id))
    .collect();
  items.sort((a, b) => a.id - b.id);

  const itemViews = [];
  let siteDoc: Doc<"sites"> | null = null;
  for (const item of items) {
    const ticketType = await ctx.db
      .query("ticketTypes")
      .withIndex("by_numeric_id", (q) => q.eq("id", item.ticketTypeId))
      .unique();
    if (ticketType && !siteDoc) {
      siteDoc = await ctx.db
        .query("sites")
        .withIndex("by_numeric_id", (q) => q.eq("id", ticketType.siteId))
        .unique();
    }
    const tickets = await ctx.db
      .query("tickets")
      .withIndex("by_item", (q) => q.eq("bookingItemId", item.id))
      .collect();
    tickets.sort((a, b) => a.id - b.id);
    itemViews.push({
      id: item.id,
      ticketTypeId: item.ticketTypeId,
      name: ticketType?.name ?? "Ticket",
      category: ticketType?.category ?? "foreign",
      quantity: item.quantity,
      unitPriceNpr: item.unitPriceNpr,
      lineTotalNpr: item.unitPriceNpr * item.quantity,
      tickets: tickets.map((ticket) => ({
        id: ticket.id,
        status: ticket.status,
        validForDate: dateOnly(ticket.validForDate),
        usedAt: iso(ticket.usedAt),
      })),
    });
  }

  const photo = siteDoc
    ? await ctx.db
        .query("sitePhotos")
        .withIndex("by_site", (q) => q.eq("siteId", siteDoc!.id))
        .first()
    : null;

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
    holdExpiresAt: iso(booking.holdExpiresAt),
    createdAt: iso(booking.createdAt),
    site: siteDoc
      ? {
          id: siteDoc.id,
          name: localized(lang, siteDoc.name, siteDoc.nameNe),
          nameNe: siteDoc.nameNe ?? null,
          photoUrl: photo?.url ?? null,
          latitude: siteDoc.latitude,
          longitude: siteDoc.longitude,
        }
      : null,
    items: itemViews,
    payments: payments.map((payment) => ({
      id: payment.id,
      gateway: payment.gateway,
      status: payment.status,
      amountNpr: payment.amountNpr,
      gatewayTxnId: payment.gatewayTxnId ?? null,
      createdAt: iso(payment.createdAt),
    })),
  };
}
