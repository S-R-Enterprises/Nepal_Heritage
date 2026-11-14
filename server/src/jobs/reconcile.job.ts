import type { Gateway, PaymentStatus } from '@prisma/client';
import { prisma } from '../db/prisma';
import { gatewayAdapter } from '../modules/payments/gateways';
import { logger } from '../common/utils/logger';

export interface ReconciliationItem {
  paymentId: string;
  bookingId: string;
  gateway: Gateway;
  localStatus: PaymentStatus;
  gatewayState: string | null;
  localAmountNpr: number;
  gatewayAmountNpr: number | null;
  mismatch: string | null;
}

export interface ReconciliationReport {
  date: string;
  checked: number;
  mismatches: number;
  items: ReconciliationItem[];
}

function dayBounds(date: string): { start: Date; end: Date; label: string } {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(date);
  if (!match) throw new Error('Reconciliation date must be YYYY-MM-DD');
  const [, year, month, day] = match;
  const start = new Date(Date.UTC(Number(year), Number(month) - 1, Number(day)));
  const end = new Date(start.getTime() + 86_400_000);
  return { start, end, label: `${year}-${month}-${day}` };
}

/** Compares local payments with the gateway's own records for one UTC day. */
export async function reconciliationReport(date: string): Promise<ReconciliationReport> {
  const { start, end, label } = dayBounds(date);
  const payments = await prisma.payment.findMany({
    where: { createdAt: { gte: start, lt: end } },
    orderBy: { createdAt: 'asc' },
    take: 1000,
  });

  const items: ReconciliationItem[] = [];
  for (const payment of payments) {
    const localAmountNpr = Number(payment.amountNpr);
    const item: ReconciliationItem = {
      paymentId: payment.id.toString(),
      bookingId: payment.bookingId.toString(),
      gateway: payment.gateway,
      localStatus: payment.status,
      gatewayState: null,
      localAmountNpr,
      gatewayAmountNpr: null,
      mismatch: null,
    };

    // Failed payments never reached the gateway successfully, so there is
    // nothing to compare. Pending and successful payments must match.
    if (payment.status !== 'failed') {
      try {
        const adapter = gatewayAdapter(payment.gateway);
        if (!adapter.lookup) {
          item.mismatch = 'LOOKUP_UNAVAILABLE';
        } else {
          const result = await adapter.lookup({
            providerRef: payment.gatewayTxnId,
            amountNpr: localAmountNpr,
          });
          item.gatewayState = result.state;
          item.gatewayAmountNpr = result.amountNpr;

          if (payment.status === 'success' && result.state !== 'paid') {
            item.mismatch = 'GATEWAY_NOT_PAID';
          } else if (payment.status === 'initiated' && result.state === 'paid') {
            item.mismatch = 'LOCAL_NOT_COMPLETED';
          } else if (
            result.amountNpr !== null &&
            Math.abs(result.amountNpr - localAmountNpr) > 0.01
          ) {
            item.mismatch = 'AMOUNT_MISMATCH';
          }
        }
      } catch (error) {
        item.mismatch = 'LOOKUP_FAILED';
        item.gatewayState = null;
        logger.warn(
          { err: error, paymentId: payment.id.toString() },
          'Reconciliation lookup failed',
        );
      }
    }

    items.push(item);
  }

  return {
    date: label,
    checked: items.length,
    mismatches: items.filter((item) => item.mismatch !== null).length,
    items,
  };
}

function yesterdayUtc(): string {
  const now = new Date();
  const date = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() - 1));
  return date.toISOString().slice(0, 10);
}

/** Daily job: reconcile yesterday, log the result and write an audit row. */
export async function runDailyReconciliation(date = yesterdayUtc()) {
  const report = await reconciliationReport(date);
  await prisma.auditLog.create({
    data: {
      actorId: null,
      action: 'system.reconciliation',
      targetType: 'payment',
      targetId: 0n,
      details: {
        date: report.date,
        checked: report.checked,
        mismatches: report.mismatches,
        mismatchItems: report.items
          .filter((item) => item.mismatch)
          .slice(0, 50)
          .map((item) => ({
            paymentId: item.paymentId,
            gateway: item.gateway,
            localStatus: item.localStatus,
            gatewayState: item.gatewayState,
            reason: item.mismatch,
          })),
      },
    },
  });

  if (report.mismatches > 0) {
    logger.error(
      { date: report.date, checked: report.checked, mismatches: report.mismatches },
      'Payment reconciliation found mismatches',
    );
  } else {
    logger.info({ date: report.date, checked: report.checked }, 'Payment reconciliation clean');
  }

  return report;
}
