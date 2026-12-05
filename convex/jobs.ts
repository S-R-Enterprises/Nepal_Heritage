/**
 * Scheduled maintenance. Express used `setInterval`; Convex crons call these
 * internal functions instead.
 */

import { v } from "convex/values";
import { internalMutation } from "./_generated/server";
import { writeAudit } from "./lib/audit";
import { DAY_MS, now } from "./lib/time";

/** Release unpaid holds so the seats become available again. */
export const expireHolds = internalMutation({
  args: {},
  handler: async (ctx) => {
    const stale = await ctx.db
      .query("bookings")
      .withIndex("by_status_holdExpiresAt", (q) =>
        q.eq("status", "pending").lte("holdExpiresAt", now()),
      )
      .take(500);

    for (const booking of stale) {
      await ctx.db.patch(booking._id, { status: "expired" });
    }
    return { expired: stale.length };
  },
});

/**
 * Legacy/imported gem photos can still be marked `incoming` or `processing`.
 * Direct Convex uploads arrive as `ready`, so this only finishes old rows.
 */
export const processGemPhotos = internalMutation({
  args: {},
  handler: async (ctx) => {
    let promoted = 0;
    for (const status of ["incoming", "processing"] as const) {
      const photos = await ctx.db
        .query("gemPhotos")
        .withIndex("by_status", (q) => q.eq("status", status))
        .take(100);
      for (const photo of photos) {
        await ctx.db.patch(photo._id, {
          // Only public HTTPS URLs are safe to expose; legacy `private://`
          // markers point at objects Convex never received.
          status: photo.url.startsWith("https://") ? "ready" : "failed",
        });
        promoted += 1;
      }
    }
    return { promoted };
  },
});

/**
 * Drops archived raw copies after the retention window. Convex uploads do not
 * create archives today, so this mainly cleans rows imported from Postgres.
 */
export const cleanGemArchives = internalMutation({
  args: { retentionDays: v.optional(v.number()) },
  handler: async (ctx, args) => {
    const days = args.retentionDays ?? 30;
    const cutoff = now() - days * DAY_MS;
    const photos = await ctx.db.query("gemPhotos").withIndex("by_archivedAt").collect();

    let cleaned = 0;
    for (const photo of photos) {
      if (photo.archivedAt === null || photo.archivedAt >= cutoff) continue;
      if (typeof photo.archivedKey === "string" && photo.archivedKey.startsWith("kg")) {
        try {
          await ctx.storage.delete(photo.archivedKey as never);
        } catch {
          // The file may already be gone; clearing the row is still correct.
        }
      }
      await ctx.db.patch(photo._id, { archivedKey: null, archivedAt: null });
      cleaned += 1;
    }
    return { cleaned };
  },
});

function yesterdayUtc(): string {
  const date = new Date(now() - DAY_MS);
  return date.toISOString().slice(0, 10);
}

function dayBounds(date: string): { start: number; end: number; label: string } {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) {
    throw new Error("Reconciliation date must be YYYY-MM-DD");
  }
  const start = Date.parse(`${date}T00:00:00.000Z`);
  return { start, end: start + DAY_MS, label: date };
}

/**
 * Local reconciliation for yesterday's payments. It verifies invariants we can
 * check without calling the gateways: successful payments need a reference and
 * payments left in `initiated` overnight are stale.
 */
export const reconcilePayments = internalMutation({
  args: { date: v.optional(v.string()) },
  handler: async (ctx, args) => {
    const { start, end, label } = dayBounds(args.date ?? yesterdayUtc());
    const payments = await ctx.db
      .query("payments")
      .withIndex("by_createdAt", (q) => q.gte("createdAt", start).lt("createdAt", end))
      .take(1000);

    const mismatchItems: Array<{
      paymentId: string;
      gateway: string;
      localStatus: string;
      reason: string;
    }> = [];

    for (const payment of payments) {
      let reason: string | null = null;
      if (payment.status === "success" && !payment.gatewayTxnId) {
        reason = "MISSING_GATEWAY_TXN";
      } else if (payment.status === "initiated") {
        reason = "STALE_INITIATED";
      } else if (typeof payment.amountNpr !== "number" || payment.amountNpr <= 0) {
        reason = "INVALID_AMOUNT";
      }
      if (reason) {
        mismatchItems.push({
          paymentId: String(payment.id),
          gateway: String(payment.gateway),
          localStatus: String(payment.status),
          reason,
        });
      }
    }

    const report = {
      date: label,
      checked: payments.length,
      mismatches: mismatchItems.length,
      items: mismatchItems.slice(0, 50),
    };

    await writeAudit(ctx, {
      actorId: null,
      action: "system.reconciliation",
      targetType: "payment",
      targetId: 0,
      details: report,
    });

    return report;
  },
});
