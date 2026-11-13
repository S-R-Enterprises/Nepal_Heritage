import pino from 'pino';
import { env, isProduction } from '../../config/env';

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
    ],
    censor: '[redacted]',
  },
});
