import { logger } from '../common/utils/logger';
import { expireStaleBookings } from '../modules/bookings/bookings.service';

const INTERVAL_MS = 60_000;

async function run() {
  try {
    const expired = await expireStaleBookings();
    if (expired > 0) {
      logger.info({ expired }, 'Expired unpaid booking holds');
    }
  } catch (error) {
    logger.error({ err: error }, 'Failed to expire booking holds');
  }
}

/** Starts the once-a-minute hold-expiry job. Returns a stop function. */
export function startScheduler(): () => void {
  void run();
  const timer = setInterval(() => void run(), INTERVAL_MS);
  timer.unref();
  return () => clearInterval(timer);
}
