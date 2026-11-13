import rateLimit from 'express-rate-limit';
import { env } from '../../config/env';

const message = {
  error: { code: 'RATE_LIMITED', message: 'Too many requests. Please wait a moment.' },
};

/** Default per-user limit applied after authentication. */
export const apiRateLimit = rateLimit({
  windowMs: 60_000,
  limit: env.RATE_LIMIT_PER_MIN,
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  keyGenerator: (req) => req.user?.id.toString() ?? req.ip ?? 'unknown',
  message,
});

/** Tighter limit for unauthenticated sign-in syncing, keyed by IP. */
export const authRateLimit = rateLimit({
  windowMs: 60_000,
  limit: env.AUTH_RATE_LIMIT_PER_MIN,
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  message,
});
