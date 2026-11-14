import 'dotenv/config';
import { envSchema, formatEnvIssues } from './envSchema';

const parsed = envSchema.safeParse(process.env);

if (!parsed.success) {
  // eslint-disable-next-line no-console
  console.error(`Invalid environment configuration:\n  ${formatEnvIssues(parsed.error)}`);
  process.exit(1);
}

export const env = parsed.data;

export const isProduction = env.NODE_ENV === 'production';

export const corsOrigins = env.CORS_ORIGINS.split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);
