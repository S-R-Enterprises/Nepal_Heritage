import type { RequestHandler } from 'express';
import { badRequest } from '../errors/AppError';

const KEY_PATTERN = /^[A-Za-z0-9_.:-]{8,64}$/;

/**
 * Reads the optional Idempotency-Key header. Routes that use it treat a repeat
 * of the same key as the same operation instead of creating a duplicate.
 */
export const readIdempotencyKey: RequestHandler = (req, _res, next) => {
  const header = req.header('idempotency-key');
  if (!header) return next();

  const key = header.trim();
  if (!KEY_PATTERN.test(key)) {
    return next(
      badRequest(
        'INVALID_IDEMPOTENCY_KEY',
        'The Idempotency-Key must be 8 to 64 letters, digits, dots, colons, dashes or underscores.',
      ),
    );
  }

  req.idempotencyKey = key;
  return next();
};
