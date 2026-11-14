import rateLimit, { ipKeyGenerator } from 'express-rate-limit';
import { env } from '../../config/env';

const message = {
  error: { code: 'RATE_LIMITED', message: 'Too many requests. Please wait a moment.' },
};

const ipKey = (ip: string | undefined) => ipKeyGenerator(ip ?? 'unknown');

/** Default per-user limit applied after authentication. */
export const apiRateLimit = rateLimit({
  windowMs: 60_000,
  limit: env.RATE_LIMIT_PER_MIN,
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  keyGenerator: (req) => req.user?.id.toString() ?? ipKey(req.ip),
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

/**
 * Unauthenticated gateway webhooks and hosted checkout pages. These routes
 * cannot use apiRateLimit (no signed-in user), so cap them by IP.
 */
export const publicRateLimit = rateLimit({
  windowMs: 60_000,
  limit: env.PUBLIC_RATE_LIMIT_PER_MIN,
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  keyGenerator: (req) => ipKey(req.ip),
  message,
});
