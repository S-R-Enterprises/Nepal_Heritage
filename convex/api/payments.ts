import { v } from "convex/values";
import type { MutationCtx } from "../_generated/server";
import { internalMutation, internalQuery } from "../_generated/server";
import { apiArgs } from "../lib/args";
import {
  fail,
  isRecord,
  ok,
  raw,
  readNumber,
  readString,
  validationError,
} from "../lib/api";
import { requireUser } from "../lib/auth";
import { bookingView } from "../lib/bookingView";
import { nextId } from "../lib/ids";
import {
  paymentsMode,
  paymentConfigView,
  publicSiteUrl,
} from "../lib/paymentConfig";
import { finalizePayment, newQrToken } from "../lib/payments";
import { iso } from "../lib/time";

function mapPayment(payment: {
  id: number;
  bookingId: number;
  gateway: "esewa" | "khalti";
  status: "initiated" | "success" | "failed" | "refunded";
  flow: string;
  amountNpr: number;
  gatewayTxnId?: string;
  createdAt: number;
}) {
  return {
    id: payment.id,
    bookingId: payment.bookingId,
    gateway: payment.gateway,
    status: payment.status,
    flow: payment.flow === "intent" ? "intent" : "epay",
    amountNpr: payment.amountNpr,
    gatewayTxnId: payment.gatewayTxnId ?? null,
    createdAt: iso(payment.createdAt),
  };
}

function gatewayFrom(query: Record<string, unknown>): "esewa" | "khalti" | null {
  const gateway = readString(query.gateway);
  return gateway === "esewa" || gateway === "khalti" ? gateway : null;
}

function validIdempotencyKey(key: string | null): string | null {
  if (!key) return null;
  return /^[A-Za-z0-9_.:-]{8,64}$/.test(key) ? key : null;
}

/** Only one payment per booking may be waiting on the gateway. */
async function failOtherInitiated(
  ctx: MutationCtx,
  bookingId: number,
  keepPaymentId: number,
) {
  const rows = await ctx.db
    .query("payments")
    .withIndex("by_booking", (q) => q.eq("bookingId", bookingId))
    .collect();
  const now = Date.now();
  for (const row of rows) {
    if (row.id !== keepPaymentId && row.status === "initiated") {
      await ctx.db.patch(row._id, { status: "failed", updatedAt: now });
    }
  }
}

function checkoutUrlFor(
  payment: { id: number; checkoutToken?: string; flow: string },
): string | null {
  if (!payment.checkoutToken) return null;
  const base = publicSiteUrl();
  return payment.flow === "intent"
    ? `${base}/api/v1/payments/esewa/intent/${payment.id}?token=${payment.checkoutToken}`
    : `${base}/api/v1/payments/esewa/checkout/${payment.id}?token=${payment.checkoutToken}`;
}

export const config = internalQuery({
  args: {},
  handler: async () => {
    const cfg = paymentConfigView();
    return raw({ data: cfg, ...cfg });
  },
});

export const initiate = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const gateway = gatewayFrom(query);
    if (!gateway) {
      return fail(404, "NOT_FOUND", "That payment gateway is not supported.");
    }
    const input = isRecord(args.body) ? args.body : {};
    const bookingId = readNumber(input.bookingId);
    if (!bookingId) {
      return validationError("Choose a booking to pay for.");
    }
    const flowRaw = readString(input.flow);
    // Hosted ePay is the flow implemented by the Convex checkout page. The
    // native Intent flow needs a server-to-server gateway call, so in live
    // mode it falls back to ePay rather than returning a dead checkout URL.
    const flow =
      paymentsMode() === "live"
        ? "epay"
        : flowRaw === "intent"
          ? "intent"
          : "epay";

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
        .query("payments")
        .withIndex("by_idempotency", (q) =>
          q.eq("idempotencyKey", idempotencyKey),
        )
        .unique();
      if (existing) {
        const existingBooking = await ctx.db
          .query("bookings")
          .withIndex("by_numeric_id", (q) => q.eq("id", existing.bookingId))
          .unique();
        if (!existingBooking || existingBooking.userId !== auth.user.id) {
          return fail(
            409,
            "IDEMPOTENCY_KEY_REUSED",
            "That request key is already in use.",
          );
        }
        if (
          existing.bookingId !== bookingId ||
          existing.gateway !== gateway
        ) {
          return fail(
            409,
            "IDEMPOTENCY_KEY_REUSED",
            "That request key was used for a different payment.",
          );
        }
        if (existing.status === "success") {
          return ok({
            payment: mapPayment(existing),
            checkoutUrl: null,
            mock: paymentsMode() === "mock",
            reused: true,
          });
        }
        if (existing.status === "refunded") {
          return fail(
            409,
            "BOOKING_NOT_PAYABLE",
            "This booking can no longer be paid.",
          );
        }
        // Re-initiating revives a stale/failed row, so the booking must still
        // be payable; otherwise a webhook could confirm an expired hold.
        if (existingBooking.status === "paid") {
          return fail(
            409,
            "BOOKING_ALREADY_PAID",
            "This booking is already paid.",
          );
        }
        if (existingBooking.status !== "pending") {
          return fail(
            409,
            "BOOKING_NOT_PAYABLE",
            "This booking can no longer be paid.",
          );
        }
        if (existingBooking.holdExpiresAt <= Date.now()) {
          await ctx.db.patch(existingBooking._id, { status: "expired" });
          return fail(
            409,
            "BOOKING_EXPIRED",
            "The booking hold expired. Choose tickets again to get a fresh price and hold.",
          );
        }

        // A retry after a failed attempt reuses the same record, so the
        // client can keep one idempotency key for the whole checkout.
        await failOtherInitiated(ctx, existing.bookingId, existing.id);
        const checkoutToken = existing.checkoutToken ?? newQrToken();
        const now = Date.now();
        await ctx.db.patch(existing._id, {
          status: "initiated",
          flow,
          gatewayTxnId: `NH-${existing.id}-${newQrToken().slice(0, 12)}`,
          checkoutToken,
          esewaBookingId: undefined,
          esewaCorrelationId: undefined,
          updatedAt: now,
        });
        const refreshed = (await ctx.db.get(existing._id))!;
        return ok({
          payment: mapPayment(refreshed),
          checkoutUrl:
            paymentsMode() === "mock" ? null : checkoutUrlFor(refreshed),
          mock: paymentsMode() === "mock",
          reused: true,
        });
      }
    }

    const booking = await ctx.db
      .query("bookings")
      .withIndex("by_numeric_id", (q) => q.eq("id", bookingId))
      .unique();
    if (!booking || booking.userId !== auth.user.id) {
      return fail(404, "BOOKING_NOT_FOUND", "That booking was not found.");
    }
    if (booking.status === "paid") {
      return fail(409, "BOOKING_ALREADY_PAID", "This booking is already paid.");
    }
    if (booking.status !== "pending") {
      return fail(
        409,
        "BOOKING_NOT_PAYABLE",
        "This booking can no longer be paid.",
      );
    }
    if (booking.holdExpiresAt <= Date.now()) {
      await ctx.db.patch(booking._id, { status: "expired" });
      return fail(
        409,
        "BOOKING_EXPIRED",
        "The booking hold expired. Choose tickets again to get a fresh price and hold.",
      );
    }

    const paymentId = await nextId(ctx, "payments");
    const key =
      idempotencyKey ??
      `pay_${booking.id}_${newQrToken().slice(0, 16)}`;
    // Avoid leaving older initiated rows that a webhook could still confirm.
    await failOtherInitiated(ctx, booking.id, paymentId);
    const providerRef = `NH-${paymentId}-${newQrToken().slice(0, 12)}`;
    const now = Date.now();
    const checkoutToken = newQrToken();
    await ctx.db.insert("payments", {
      id: paymentId,
      bookingId: booking.id,
      gateway,
      idempotencyKey: key,
      amountNpr: booking.totalNpr,
      status: "initiated",
      flow,
      gatewayTxnId: providerRef,
      checkoutToken,
      createdAt: now,
      updatedAt: now,
    });
    const payment = (await ctx.db
      .query("payments")
      .withIndex("by_numeric_id", (q) => q.eq("id", paymentId))
      .unique())!;

    if (paymentsMode() === "mock") {
      return ok({
        payment: mapPayment(payment),
        checkoutUrl: null,
        mock: true,
        reused: false,
      });
    }

    if (gateway === "khalti") {
      await ctx.db.patch(payment._id, { status: "failed", updatedAt: Date.now() });
      return fail(
        503,
        "KHALTI_NOT_CONFIGURED",
        "Khalti payments are not enabled on this deployment.",
      );
    }

    return ok({
      payment: mapPayment(payment),
      checkoutUrl: checkoutUrlFor({
        id: paymentId,
        checkoutToken,
        flow,
      }),
      mock: false,
      reused: false,
    });
  },
});

export const confirm = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const gateway = gatewayFrom(query);
    if (!gateway) {
      return fail(404, "NOT_FOUND", "That payment gateway is not supported.");
    }
    const input = isRecord(args.body) ? args.body : {};
    const paymentId = readNumber(input.paymentId);
    if (!paymentId) return validationError("Choose a payment to confirm.");

    const payment = await ctx.db
      .query("payments")
      .withIndex("by_numeric_id", (q) => q.eq("id", paymentId))
      .unique();
    if (!payment || payment.gateway !== gateway) {
      return fail(404, "PAYMENT_NOT_FOUND", "That payment was not found.");
    }
    const booking = await ctx.db
      .query("bookings")
      .withIndex("by_numeric_id", (q) => q.eq("id", payment.bookingId))
      .unique();
    if (!booking || booking.userId !== auth.user.id) {
      return fail(404, "PAYMENT_NOT_FOUND", "That payment was not found.");
    }
    if (booking.status === "paid" || payment.status === "success") {
      return ok(await bookingView(ctx, booking, args.lang));
    }
    if (booking.status !== "pending") {
      return fail(
        409,
        "BOOKING_NOT_PAYABLE",
        "This booking can no longer be paid.",
      );
    }
    if (booking.holdExpiresAt <= Date.now()) {
      await ctx.db.patch(booking._id, { status: "expired" });
      await ctx.db.patch(payment._id, { status: "failed", updatedAt: Date.now() });
      return fail(
        409,
        "BOOKING_EXPIRED",
        "The booking hold expired before payment completed.",
      );
    }
    if (paymentsMode() !== "mock") {
      return fail(
        409,
        "PAYMENT_PENDING",
        "The gateway has not confirmed the payment yet. Check again in a moment.",
      );
    }

    const result = await finalizePayment(ctx, payment, payment.gatewayTxnId ?? null);
    if (!result.ok) return fail(409, result.code, result.message);
    const updated = (await ctx.db.get(booking._id))!;
    return ok(await bookingView(ctx, updated, args.lang));
  },
});

export const cancel = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const gateway = gatewayFrom(query);
    const input = isRecord(args.body) ? args.body : {};
    const paymentId = readNumber(input.paymentId);
    if (!gateway || !paymentId) {
      return fail(404, "PAYMENT_NOT_FOUND", "That payment was not found.");
    }
    if (gateway !== "esewa") {
      return fail(
        404,
        "PAYMENT_NOT_FOUND",
        "Only eSewa Intent payments can be cancelled.",
      );
    }
    const payment = await ctx.db
      .query("payments")
      .withIndex("by_numeric_id", (q) => q.eq("id", paymentId))
      .unique();
    if (!payment || payment.gateway !== gateway) {
      return fail(404, "PAYMENT_NOT_FOUND", "That payment was not found.");
    }
    const booking = await ctx.db
      .query("bookings")
      .withIndex("by_numeric_id", (q) => q.eq("id", payment.bookingId))
      .unique();
    if (!booking || booking.userId !== auth.user.id) {
      return fail(404, "PAYMENT_NOT_FOUND", "That payment was not found.");
    }
    if (payment.status === "success" || booking.status === "paid") {
      return fail(
        409,
        "PAYMENT_ALREADY_PAID",
        "A completed payment cannot be cancelled.",
      );
    }
    if (payment.flow !== "intent") {
      return fail(
        409,
        "CANCEL_UNSUPPORTED",
        "Only eSewa Intent bookings can be cancelled.",
      );
    }
    if (booking.status !== "pending") {
      return fail(
        409,
        "BOOKING_NOT_PAYABLE",
        "This booking can no longer be changed.",
      );
    }
    await ctx.db.patch(payment._id, { status: "failed", updatedAt: Date.now() });
    return ok({ ok: true });
  },
});

export const lookup = internalQuery({
  args: { paymentId: v.number() },
  handler: async (ctx, args) => {
    const payment = await ctx.db
      .query("payments")
      .withIndex("by_numeric_id", (q) => q.eq("id", args.paymentId))
      .unique();
    if (!payment) return null;
    const booking = await ctx.db
      .query("bookings")
      .withIndex("by_numeric_id", (q) => q.eq("id", payment.bookingId))
      .unique();
    return { payment, booking };
  },
});

export const applyPaid = internalMutation({
  args: {
    paymentId: v.number(),
    providerRef: v.union(v.string(), v.null()),
    gatewayBookingId: v.union(v.string(), v.null()),
    gatewayCorrelationId: v.union(v.string(), v.null()),
  },
  handler: async (ctx, args) => {
    const payment = await ctx.db
      .query("payments")
      .withIndex("by_numeric_id", (q) => q.eq("id", args.paymentId))
      .unique();
    if (!payment) {
      return fail(404, "PAYMENT_NOT_FOUND", "That payment was not found.");
    }
    await ctx.db.patch(payment._id, {
      esewaBookingId: args.gatewayBookingId ?? payment.esewaBookingId,
      esewaCorrelationId:
        args.gatewayCorrelationId ?? payment.esewaCorrelationId,
      updatedAt: Date.now(),
    });
    const result = await finalizePayment(
      ctx,
      (await ctx.db.get(payment._id))!,
      args.providerRef,
    );
    if (!result.ok) return fail(409, result.code, result.message);
    return ok({ bookingId: result.bookingId });
  },
});

export const applyFailed = internalMutation({
  args: {
    paymentId: v.number(),
    cancelBooking: v.boolean(),
    providerRef: v.union(v.string(), v.null()),
  },
  handler: async (ctx, args) => {
    const payment = await ctx.db
      .query("payments")
      .withIndex("by_numeric_id", (q) => q.eq("id", args.paymentId))
      .unique();
    if (!payment) {
      return fail(404, "PAYMENT_NOT_FOUND", "That payment was not found.");
    }
    await ctx.db.patch(payment._id, {
      status: "failed",
      gatewayTxnId: args.providerRef ?? payment.gatewayTxnId,
      updatedAt: Date.now(),
    });
    if (args.cancelBooking) {
      const booking = await ctx.db
        .query("bookings")
        .withIndex("by_numeric_id", (q) => q.eq("id", payment.bookingId))
        .unique();
      if (booking && booking.status === "pending") {
        await ctx.db.patch(booking._id, { status: "cancelled" });
      }
    }
    return ok({ ok: true });
  },
});

export const webhook = internalMutation({
  args: {
    gateway: v.union(v.literal("esewa"), v.literal("khalti")),
    payload: v.any(),
    verified: v.boolean(),
    rawPayload: v.any(),
  },
  handler: async (ctx, args) => {
    const payload = isRecord(args.payload) ? args.payload : {};
    const refs = [
      payload.transaction_uuid,
      payload.transaction_code,
      payload.correlation_id,
      payload.booking_id,
      payload.pidx,
      payload.purchase_order_id,
    ]
      .map((value) => (value == null ? "" : String(value)))
      .filter((value, index, list) => value && list.indexOf(value) === index);
    if (refs.length === 0) {
      return raw({ received: true, processed: false, reason: "missing_reference" });
    }

    let payment = null;
    for (const ref of refs) {
      payment = await ctx.db
        .query("payments")
        .withIndex("by_gateway_txn", (q) => q.eq("gatewayTxnId", ref))
        .unique();
      if (payment) break;
      payment = await ctx.db
        .query("payments")
        .withIndex("by_correlation", (q) => q.eq("esewaCorrelationId", ref))
        .first();
      if (payment) break;
    }
    if (!payment) {
      return raw({
        received: true,
        processed: false,
        reason: "payment_not_found",
      });
    }

    await ctx.db.insert("paymentEvents", {
      id: await nextId(ctx, "paymentEvents"),
      paymentId: payment.id,
      eventType: "webhook",
      payloadHash: newQrToken(),
      rawPayload: args.rawPayload,
      signatureValid: args.verified,
      receivedAt: Date.now(),
    });

    if (!args.verified) {
      return raw({
        received: true,
        processed: false,
        reason: "invalid_signature",
      });
    }
    if (payment.status === "success") {
      return raw({
        received: true,
        processed: true,
        state: "duplicate",
      });
    }
    const booking = await ctx.db
      .query("bookings")
      .withIndex("by_numeric_id", (q) => q.eq("id", payment.bookingId))
      .unique();
    if (!booking || booking.status !== "pending") {
      return raw({
        received: true,
        processed: false,
        reason: "booking_not_pending",
      });
    }

    const status = String(payload.status ?? "").toUpperCase();
    if (["FAILED", "CANCELED", "CANCELLED", "REVERTED"].includes(status)) {
      await ctx.db.patch(payment._id, { status: "failed", updatedAt: Date.now() });
      await ctx.db.patch(booking._id, { status: "cancelled" });
      return raw({ received: true, processed: true, state: "failed" });
    }

    const result = await finalizePayment(
      ctx,
      payment,
      payment.gatewayTxnId ?? null,
    );
    if (!result.ok) {
      return raw({
        received: true,
        processed: false,
        reason: result.code.toLowerCase(),
      });
    }
    return raw({ received: true, processed: true, state: "paid" });
  },
});

export const checkoutInfo = internalQuery({
  args: { paymentId: v.number(), token: v.string() },
  handler: async (ctx, args) => {
    const payment = await ctx.db
      .query("payments")
      .withIndex("by_numeric_id", (q) => q.eq("id", args.paymentId))
      .unique();
    if (!payment || payment.gateway !== "esewa") {
      return fail(404, "PAYMENT_NOT_FOUND", "That payment was not found.");
    }
    if (!payment.checkoutToken || payment.checkoutToken !== args.token) {
      return fail(
        403,
        "INVALID_CHECKOUT_TOKEN",
        "This checkout link is not valid.",
      );
    }
    if (paymentsMode() === "mock") {
      return fail(
        409,
        "PAYMENTS_IN_MOCK_MODE",
        "Payments are in mock mode. Confirm the payment from the app instead.",
      );
    }
    const booking = await ctx.db
      .query("bookings")
      .withIndex("by_numeric_id", (q) => q.eq("id", payment.bookingId))
      .unique();
    if (!booking) {
      return fail(404, "PAYMENT_NOT_FOUND", "That payment was not found.");
    }
    if (payment.status === "success" || booking.status === "paid") {
      return raw({ paid: true, payment, booking });
    }
    if (booking.status !== "pending") {
      return raw({ closed: true, payment, booking });
    }
    const items = await ctx.db
      .query("bookingItems")
      .withIndex("by_booking", (q) => q.eq("bookingId", booking.id))
      .collect();
    let siteName = "Nepal Heritage";
    if (items[0]) {
      const ticketType = await ctx.db
        .query("ticketTypes")
        .withIndex("by_numeric_id", (q) => q.eq("id", items[0].ticketTypeId))
        .unique();
      if (ticketType) {
        const site = await ctx.db
          .query("sites")
          .withIndex("by_numeric_id", (q) => q.eq("id", ticketType.siteId))
          .unique();
        if (site) siteName = site.name;
      }
    }
    return raw({
      paid: false,
      closed: false,
      payment,
      booking,
      siteName,
    });
  },
});
