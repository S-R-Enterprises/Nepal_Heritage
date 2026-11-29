import pino from 'pino';
import { env, isProduction } from '../../config/env';

/** Request paths never include coordinates, tokens or photo keys in logs. */
export function safeLogPath(rawUrl?: string): string {
  if (!rawUrl) return '';
  const pathname = rawUrl.split('?')[0] ?? '';
  const gemId = pathname.match(/^\/api\/v1\/(?:admin\/)?gems\/(\d+)/)?.[1];
  if (!gemId) return pathname;
  return `${pathname.replace(gemId, ':id')}?gemId=${gemId}`;
}

export const logger = pino({
  level: isProduction ? 'info' : 'debug',
  base: { service: 'nepal-heritage-api', env: env.NODE_ENV },
  redact: {
    paths: [
      'req.headers.authorization',
      'req.headers.cookie',
      'req.body.password',
      'req.body.token',
      'req.body.idToken',
      'req.body.fcmToken',
      '*.email',
      '*.phone',
      // Coordinates, capture times and private object paths never reach logs.
      'req.query.lat',
      'req.query.lng',
      'req.query.latitude',
      'req.query.longitude',
      'req.body.lat',
      'req.body.lng',
      'req.body.latitude',
      'req.body.longitude',
      'req.body.originalLat',
      'req.body.originalLng',
      'req.body.photoKeys',
      '*.latitude',
      '*.longitude',
      '*.accuracyM',
      '*.capturedAt',
      '*.storageKey',
      '*.processedKey',
      '*.archivedKey',
    ],
    censor: '[redacted]',
  },
});
