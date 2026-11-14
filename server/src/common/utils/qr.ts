import { createHmac, randomBytes, timingSafeEqual } from 'node:crypto';
import { env } from '../../config/env';

/** 64 hex characters, which fits tickets.qr_token CHAR(64). */
export function newQrToken(): string {
  return randomBytes(32).toString('hex');
}

/**
 * Optional signed wrapper around a raw QR token. The app renders whatever the
 * API returns, so turning QR_HMAC_SECRET on does not require an app release.
 */
export function signQrToken(token: string): string {
  if (!env.QR_HMAC_SECRET) return token;
  const signature = createHmac('sha256', env.QR_HMAC_SECRET).update(token).digest('hex');
  return `NH1.${token}.${signature}`;
}

export function verifyQrToken(value: string): string | null {
  const token = value.trim();
  if (!env.QR_HMAC_SECRET) {
    return /^[a-f0-9]{64}$/i.test(token) ? token.toLowerCase() : null;
  }

  const [prefix, raw, signature] = token.split('.');
  if (prefix !== 'NH1' || !raw || !signature) return null;

  const expected = createHmac('sha256', env.QR_HMAC_SECRET).update(raw).digest('hex');
  const a = Buffer.from(signature, 'hex');
  const b = Buffer.from(expected, 'hex');
  if (a.length !== b.length || !timingSafeEqual(a, b)) return null;
  return raw;
}
