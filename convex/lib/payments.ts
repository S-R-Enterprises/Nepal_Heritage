import type { Doc } from "../_generated/dataModel";
import type { MutationCtx } from "../_generated/server";
import { nextId } from "./ids";

/** 64 lowercase hex characters, matching the legacy QR token format. */
export function newQrToken(): string {
  try {
    const bytes = new Uint8Array(32);
    crypto.getRandomValues(bytes);
    return Array.from(bytes)
      .map((byte) => byte.toString(16).padStart(2, "0"))
      .join("");
  } catch {
    let token = "";
    while (token.length < 64) {
      token += Math.floor(Math.random() * 0xffffffff)
        .toString(16)
        .padStart(8, "0");
    }
    return token.slice(0, 64);
  }
}

export type FinalizeOutcome =
  | { ok: true; bookingId: number }
  | { ok: false; code: string; message: string };

export async function finalizePayment(
  ctx: MutationCtx,
  payment: Doc<"payments">,
  providerRef: string | null,
): Promise<FinalizeOutcome> {
  if (payment.status === "success") {
    return { ok: true, bookingId: payment.bookingId };
  }
  const booking = await ctx.db
    .query("bookings")
    .withIndex("by_numeric_id", (q) => q.eq("id", payment.bookingId))
    .unique();
  if (!booking) {
    return { ok: false, code: "BOOKING_NOT_FOUND", message: "That booking was not found." };
  }
  if (booking.status === "paid") {
    await ctx.db.patch(payment._id, {
      status: "success",
      gatewayTxnId: providerRef || payment.gatewayTxnId,
      updatedAt: Date.now(),
    });
    return { ok: true, bookingId: booking.id };
  }
  if (booking.status !== "pending") {
    return {
      ok: false,
      code: "BOOKING_NOT_PAYABLE",
      message: "This booking can no longer be paid.",
    };
  }

  await ctx.db.patch(payment._id, {
    status: "success",
    gatewayTxnId: providerRef || payment.gatewayTxnId,
    updatedAt: Date.now(),
  });
  await ctx.db.patch(booking._id, { status: "paid" });

  const items = await ctx.db
    .query("bookingItems")
    .withIndex("by_booking", (q) => q.eq("bookingId", booking.id))
    .collect();
  for (const item of items) {
    const existing = await ctx.db
      .query("tickets")
      .withIndex("by_item", (q) => q.eq("bookingItemId", item.id))
      .collect();
    if (existing.length > 0) continue;
    for (let index = 0; index < item.quantity; index += 1) {
      await ctx.db.insert("tickets", {
        id: await nextId(ctx, "tickets"),
        bookingItemId: item.id,
        qrToken: newQrToken(),
        status: "valid",
        validForDate: booking.visitDate,
        createdAt: Date.now(),
      });
    }
  }
  return { ok: true, bookingId: booking.id };
}
