import { logger } from '../common/utils/logger';
import { expireStaleBookings } from '../modules/bookings/bookings.service';
import { runDailyReconciliation } from './reconcile.job';

const INTERVAL_MS = 60_000;
const RECONCILE_CHECK_MS = 30 * 60_000;

async function expireHolds() {
  try {
    const expired = await expireStaleBookings();
    if (expired > 0) {
      logger.info({ expired }, 'Expired unpaid booking holds');
    }
  } catch (error) {
    logger.error({ err: error }, 'Failed to expire booking holds');
  }
}

let lastReconciledDate: string | null = null;

function yesterdayUtc(): string {
  const now = new Date();
  const date = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() - 1));
  return date.toISOString().slice(0, 10);
}

async function reconcileOnce() {
  const date = yesterdayUtc();
  if (lastReconciledDate === date) return;
  lastReconciledDate = date;
  try {
    await runDailyReconciliation(date);
  } catch (error) {
    // Retry on the next tick rather than silently skipping a day.
    lastReconciledDate = null;
    logger.error({ err: error }, 'Failed to reconcile payments');
  }
}

/** Starts the hold-expiry and daily reconciliation jobs. Returns a stop function. */
export function startScheduler(): () => void {
  void expireHolds();
  const holdTimer = setInterval(() => void expireHolds(), INTERVAL_MS);
  holdTimer.unref();

  const reconcileTimer = setInterval(() => void reconcileOnce(), RECONCILE_CHECK_MS);
  reconcileTimer.unref();
  const firstReconcile = setTimeout(() => void reconcileOnce(), 15_000);
  firstReconcile.unref();

  return () => {
    clearInterval(holdTimer);
    clearInterval(reconcileTimer);
    clearTimeout(firstReconcile);
  };
}
