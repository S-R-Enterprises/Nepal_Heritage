import 'dotenv/config';
import { z } from 'zod';

const envSchema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().positive().default(8080),
  DATABASE_URL: z.string().min(1, 'DATABASE_URL is required'),
  FIREBASE_SERVICE_ACCOUNT: z.string().optional(),
  FIREBASE_SERVICE_ACCOUNT_PATH: z.string().optional(),
  FIREBASE_PROJECT_ID: z.string().optional(),
  CORS_ORIGINS: z.string().default('http://localhost:8081'),
  HOLD_MINUTES: z.coerce.number().int().positive().default(15),
  RATE_LIMIT_PER_MIN: z.coerce.number().int().positive().default(100),
  AUTH_RATE_LIMIT_PER_MIN: z.coerce.number().int().positive().default(10),
  STORAGE_ENDPOINT: z.string().optional(),
  STORAGE_REGION: z.string().default('auto'),
  STORAGE_BUCKET: z.string().optional(),
  STORAGE_ACCESS_KEY: z.string().optional(),
  STORAGE_SECRET_KEY: z.string().optional(),
  STORAGE_PUBLIC_BASE_URL: z.string().optional(),
  PAYMENTS_MODE: z.enum(['mock', 'live']).default('mock'),
  PUBLIC_API_URL: z.string().url().default('http://localhost:8080/api/v1'),
  ESEWA_MERCHANT_ID: z.string().optional(),
  ESEWA_SECRET: z.string().optional(),
  ESEWA_FORM_URL: z
    .string()
    .url()
    .default('https://rc-epay.esewa.com.np/api/epay/main/v2/form'),
  ESEWA_STATUS_URL: z
    .string()
    .url()
    .default('https://rc.esewa.com.np/api/epay/transaction/status/'),
  KHALTI_SECRET_KEY: z.string().optional(),
  KHALTI_BASE_URL: z.string().url().default('https://a.khalti.com/api/v2'),
  PAYMENT_RETURN_URL: z.string().optional(),
  QR_HMAC_SECRET: z.string().optional(),
  SENTRY_DSN: z.string().optional(),
});

const parsed = envSchema.safeParse(process.env);

if (!parsed.success) {
  const issues = parsed.error.issues
    .map((issue) => `${issue.path.join('.')}: ${issue.message}`)
    .join('\n  ');
  // eslint-disable-next-line no-console
  console.error(`Invalid environment configuration:\n  ${issues}`);
  process.exit(1);
}

export const env = parsed.data;

export const isProduction = env.NODE_ENV === 'production';

export const corsOrigins = env.CORS_ORIGINS.split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);
