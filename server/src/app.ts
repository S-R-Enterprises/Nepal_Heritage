import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import pinoHttp from 'pino-http';
import { corsOrigins, isProduction } from './config/env';
import { makeJsonSafe } from './common/types/auth';
import { authenticate } from './common/middleware/authenticate';
import { apiRateLimit } from './common/middleware/rateLimit';
import { errorHandler } from './common/middleware/errorHandler';
import { notFoundHandler } from './common/middleware/notFoundHandler';
import { logger, safeLogPath } from './common/utils/logger';
import { authRoutes } from './modules/auth/auth.routes';
import { usersRoutes } from './modules/users/users.routes';
import { homeRoutes } from './modules/home/home.routes';
import { searchRoutes } from './modules/search/search.routes';
import { sitesRoutes } from './modules/sites/sites.routes';
import { treksRoutes } from './modules/treks/treks.routes';
import { eventsRoutes } from './modules/events/events.routes';
import { gemsRoutes } from './modules/gems/gems.routes';
import { progressRoutes } from './modules/progress/progress.routes';
import { uploadsRoutes } from './modules/uploads/uploads.routes';
import { bookingsRoutes } from './modules/bookings/bookings.routes';
import { paymentsPublicRoutes, paymentsRoutes } from './modules/payments/payments.routes';
import { ticketsRoutes } from './modules/tickets/tickets.routes';
import { operatorRoutes } from './modules/operator/operator.routes';
import { adminRoutes } from './modules/admin/admin.routes';
import { socialRoutes } from './modules/social/social.routes';
import { esewaSettings } from './modules/payments/payments.config';

makeJsonSafe();

export const app = express();

app.set('trust proxy', 1);
app.disable('x-powered-by');

// The hosted eSewa checkout page POSTs a signed form to the gateway, so its
// origin must be allowed by form-action. Everything else keeps Helmet's defaults.
const esewaFormOrigin = new URL(esewaSettings().formUrl).origin;

app.use(
  helmet({
    contentSecurityPolicy: {
      directives: {
        defaultSrc: ["'self'"],
        baseUri: ["'self'"],
        fontSrc: ["'self'", 'https:', 'data:'],
        formAction: ["'self'", esewaFormOrigin],
        frameAncestors: ["'self'"],
        imgSrc: ["'self'", 'data:'],
        objectSrc: ["'none'"],
        scriptSrc: ["'self'"],
        styleSrc: ["'self'", 'https:', "'unsafe-inline'"],
        upgradeInsecureRequests: isProduction ? [] : null,
      },
    },
  }),
);
app.use(
  cors({
    origin(origin, callback) {
      if (!origin || corsOrigins.includes(origin)) return callback(null, true);
      return callback(null, false);
    },
    allowedHeaders: ['Authorization', 'Content-Type', 'Accept-Language', 'Idempotency-Key'],
    methods: ['GET', 'POST', 'PATCH', 'PUT', 'DELETE', 'OPTIONS'],
    maxAge: 86400,
  }),
);
app.use(
  express.json({
    limit: '256kb',
    verify: (req, _res, buffer) => {
      // Payment webhooks need the exact bytes that were signed.
      (req as typeof req & { rawBody?: Buffer }).rawBody = Buffer.from(buffer);
    },
  }),
);
app.use(
  pinoHttp({
    logger,
    autoLogging: {
      ignore: (req) => req.url === '/api/v1/health',
    },
    // Log a pathname plus gem id, never a raw query string with coordinates.
    serializers: {
      req: (req) => ({
        method: req.method,
        url: safeLogPath(req.url),
      }),
    },
  }),
);

app.get('/api/v1/health', (_req, res) => {
  res.json({
    status: 'ok',
    service: 'nepal-heritage-api',
    environment: isProduction ? 'production' : 'development',
    timestamp: new Date().toISOString(),
    uptimeSeconds: Math.round(process.uptime()),
  });
});

// Public: gateway webhooks and hosted payment pages carry their own signature.
// Their routes apply publicRateLimit themselves so normal API traffic does not
// consume the per-IP webhook budget.
app.use('/api/v1', paymentsPublicRoutes);

app.use('/api/v1', authRoutes);

app.use('/api/v1', authenticate, apiRateLimit, usersRoutes);
app.use('/api/v1', authenticate, apiRateLimit, homeRoutes);
app.use('/api/v1', authenticate, apiRateLimit, searchRoutes);
app.use('/api/v1', authenticate, apiRateLimit, sitesRoutes);
app.use('/api/v1', authenticate, apiRateLimit, treksRoutes);
app.use('/api/v1', authenticate, apiRateLimit, eventsRoutes);
app.use('/api/v1', authenticate, apiRateLimit, gemsRoutes);
app.use('/api/v1', authenticate, apiRateLimit, progressRoutes);
app.use('/api/v1', authenticate, apiRateLimit, socialRoutes);
app.use('/api/v1', authenticate, apiRateLimit, bookingsRoutes);
app.use('/api/v1', authenticate, apiRateLimit, paymentsRoutes);
app.use('/api/v1', authenticate, apiRateLimit, ticketsRoutes);
app.use('/api/v1', authenticate, apiRateLimit, operatorRoutes);
app.use('/api/v1', authenticate, apiRateLimit, adminRoutes);
app.use('/api/v1', authenticate, apiRateLimit, uploadsRoutes);

app.use(notFoundHandler);
app.use(errorHandler);
