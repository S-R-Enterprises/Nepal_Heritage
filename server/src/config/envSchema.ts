import { z } from 'zod';

/**
 * Environment schema with production-only guards. Kept separate from env.ts so
 * tests can exercise validation without reading process.env or exiting.
 */
export const envSchema = z
  .object({
    NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
    PORT: z.coerce.number().int().positive().default(8080),
    DATABASE_URL: z.string().min(1, 'DATABASE_URL is required'),
    FIREBASE_SERVICE_ACCOUNT: z.string().optional(),
    FIREBASE_SERVICE_ACCOUNT_PATH: z.string().optional(),
    FIREBASE_PROJECT_ID: z.string().optional(),
    CORS_ORIGINS: z.string().default('http://localhost:8081'),
    // Comma-separated emails that are promoted to admin when they sign in.
    // This is the only role change that happens outside the admin endpoint.
    ADMIN_EMAILS: z.string().default(''),
    HOLD_MINUTES: z.coerce.number().int().positive().default(15),
    RATE_LIMIT_PER_MIN: z.coerce.number().int().positive().default(100),
    AUTH_RATE_LIMIT_PER_MIN: z.coerce.number().int().positive().default(10),
    PUBLIC_RATE_LIMIT_PER_MIN: z.coerce.number().int().positive().default(60),
    // Camera-first gem limits (per signed-in user, not per IP).
    GEM_DAILY_LIMIT: z.coerce.number().int().positive().default(20),
    UPLOAD_HOURLY_LIMIT: z.coerce.number().int().positive().default(30),
    GEM_PHOTO_MAX_BYTES: z.coerce.number().int().positive().default(6 * 1024 * 1024),
    GEM_PROCESS_INTERVAL_MS: z.coerce.number().int().positive().default(60_000),
    GEM_ARCHIVE_RETENTION_DAYS: z.coerce.number().int().positive().default(30),
    // Optional reverse-geocoder. Use a provider whose licence allows storing
    // the result. Processing never fails when this is unset or unavailable.
    GEM_GEOCODE_URL_TEMPLATE: z.string().optional(),
    GEM_GEOCODE_USER_AGENT: z
      .string()
      .default('NepalHeritage/1.0 (gem reverse geocoding)'),
    STORAGE_ENDPOINT: z.string().optional(),
    STORAGE_REGION: z.string().default('auto'),
    STORAGE_BUCKET: z.string().optional(),
    STORAGE_ACCESS_KEY: z.string().optional(),
    STORAGE_SECRET_KEY: z.string().optional(),
    STORAGE_PUBLIC_BASE_URL: z.string().optional(),
    PAYMENTS_MODE: z.enum(['mock', 'live']).default('mock'),
    PUBLIC_API_URL: z.string().url().default('http://localhost:8080/api/v1'),
    // eSewa developer mode. Test values default to the public sandbox so the
    // app can exercise both flows without shipping production credentials.
    ESEWA_MODE: z.enum(['test', 'production']).default('test'),
    ESEWA_DEFAULT_FLOW: z.enum(['intent', 'epay']).default('intent'),
    ESEWA_MERCHANT_ID: z.string().optional(),
    ESEWA_SECRET: z.string().optional(),
    // Blank values in a copied .env are treated as "use the default".
    ESEWA_INTENT_PRODUCT_CODE: z
      .string()
      .trim()
      .optional()
      .default('INTENT')
      .transform((code) => code || 'INTENT'),
    ESEWA_INTENT_SECRET: z.string().optional(),
    // Explicit URL overrides. When omitted, ESEWA_MODE selects the host below.
    ESEWA_FORM_URL: z.string().url().optional(),
    ESEWA_STATUS_URL: z.string().url().optional(),
    ESEWA_INTENT_BOOK_URL: z.string().url().optional(),
    ESEWA_INTENT_STATUS_URL: z.string().url().optional(),
    ESEWA_INTENT_CANCEL_URL: z.string().url().optional(),
    KHALTI_SECRET_KEY: z.string().optional(),
    KHALTI_BASE_URL: z.string().url().default('https://a.khalti.com/api/v2'),
    PAYMENT_RETURN_URL: z.string().optional(),
    QR_HMAC_SECRET: z.string().optional(),
    SENTRY_DSN: z.string().optional(),
  })
  .superRefine((value, ctx) => {
    if (value.NODE_ENV === 'production') {
      // Signed QR tokens stop a leaked ticket screenshot from being reused with
      // an edited token. Production must not fall back to raw tokens.
      if (!value.QR_HMAC_SECRET || value.QR_HMAC_SECRET.length < 32) {
        ctx.addIssue({
          code: 'custom',
          path: ['QR_HMAC_SECRET'],
          message: 'QR_HMAC_SECRET must be at least 32 characters in production',
        });
      }

      // Checkout and webhook URLs handed to a payment gateway must be HTTPS.
      if (!value.PUBLIC_API_URL.startsWith('https://')) {
        ctx.addIssue({
          code: 'custom',
          path: ['PUBLIC_API_URL'],
          message: 'PUBLIC_API_URL must use https in production',
        });
      }

      const insecureOrigin = value.CORS_ORIGINS.split(',')
        .map((origin) => origin.trim())
        .filter(Boolean)
        .find((origin) => !origin.startsWith('https://'));
      if (insecureOrigin) {
        ctx.addIssue({
          code: 'custom',
          path: ['CORS_ORIGINS'],
          message: `CORS_ORIGINS must use https in production (found ${insecureOrigin})`,
        });
      }

      // Camera gems cannot be submitted without object storage in production.
      for (const key of [
        'STORAGE_ENDPOINT',
        'STORAGE_BUCKET',
        'STORAGE_ACCESS_KEY',
        'STORAGE_SECRET_KEY',
        'STORAGE_PUBLIC_BASE_URL',
      ] as const) {
        if (!value[key]) {
          ctx.addIssue({
            code: 'custom',
            path: [key],
            message: `${key} is required in production for camera photo uploads`,
          });
        }
      }
      if (
        value.STORAGE_PUBLIC_BASE_URL &&
        !value.STORAGE_PUBLIC_BASE_URL.startsWith('https://')
      ) {
        ctx.addIssue({
          code: 'custom',
          path: ['STORAGE_PUBLIC_BASE_URL'],
          message: 'STORAGE_PUBLIC_BASE_URL must use https in production',
        });
      }
    }

    if (
      value.GEM_GEOCODE_URL_TEMPLATE &&
      (!value.GEM_GEOCODE_URL_TEMPLATE.includes('{lat}') ||
        !value.GEM_GEOCODE_URL_TEMPLATE.includes('{lon}'))
    ) {
      ctx.addIssue({
        code: 'custom',
        path: ['GEM_GEOCODE_URL_TEMPLATE'],
        message: 'GEM_GEOCODE_URL_TEMPLATE must contain {lat} and {lon}',
      });
    }

    // Selecting production eSewa mode must never silently fall back to the
    // committed sandbox credentials or to a localhost callback URL.
    if (value.ESEWA_MODE === 'production') {
      for (const key of ['ESEWA_MERCHANT_ID', 'ESEWA_SECRET', 'ESEWA_INTENT_SECRET'] as const) {
        if (!value[key]) {
          ctx.addIssue({
            code: 'custom',
            path: [key],
            message: `${key} is required when ESEWA_MODE=production`,
          });
        }
      }

      const esewaUrls = {
        PUBLIC_API_URL: value.PUBLIC_API_URL,
        ESEWA_FORM_URL: value.ESEWA_FORM_URL,
        ESEWA_STATUS_URL: value.ESEWA_STATUS_URL,
        ESEWA_INTENT_BOOK_URL: value.ESEWA_INTENT_BOOK_URL,
        ESEWA_INTENT_STATUS_URL: value.ESEWA_INTENT_STATUS_URL,
        ESEWA_INTENT_CANCEL_URL: value.ESEWA_INTENT_CANCEL_URL,
      };
      for (const [key, url] of Object.entries(esewaUrls)) {
        if (url && !url.startsWith('https://')) {
          ctx.addIssue({
            code: 'custom',
            path: [key],
            message: `${key} must use https when ESEWA_MODE=production`,
          });
        }
      }
    }

    if (value.NODE_ENV === 'production' && value.PAYMENTS_MODE === 'live') {
      const esewaReady = Boolean(value.ESEWA_MERCHANT_ID && value.ESEWA_SECRET);
      const khaltiReady = Boolean(value.KHALTI_SECRET_KEY);
      if (!esewaReady && !khaltiReady) {
        ctx.addIssue({
          code: 'custom',
          path: ['PAYMENTS_MODE'],
          message:
            'Live payments need eSewa (ESEWA_MERCHANT_ID + ESEWA_SECRET) or Khalti (KHALTI_SECRET_KEY) credentials',
        });
      }
      if (
        value.ESEWA_MODE === 'production' &&
        esewaReady &&
        value.ESEWA_DEFAULT_FLOW === 'intent' &&
        !value.ESEWA_INTENT_SECRET
      ) {
        ctx.addIssue({
          code: 'custom',
          path: ['ESEWA_INTENT_SECRET'],
          message: 'Production Intent payments need an explicit ESEWA_INTENT_SECRET',
        });
      }
    }
  });

export type Env = z.infer<typeof envSchema>;

/** Formats Zod issues for the startup error message. */
export function formatEnvIssues(error: z.ZodError): string {
  return error.issues.map((issue) => `${issue.path.join('.')}: ${issue.message}`).join('\n  ');
}
