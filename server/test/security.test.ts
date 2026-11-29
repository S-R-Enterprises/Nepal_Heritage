import { createHmac } from 'node:crypto';
import { describe, expect, it } from 'vitest';
import type { NextFunction, Request, Response } from 'express';
import type { UserRole } from '@prisma/client';
import { env } from '../src/config/env';
import { envSchema } from '../src/config/envSchema';
import { AppError } from '../src/common/errors/AppError';
import { readIdempotencyKey } from '../src/common/middleware/idempotency';
import { requireRole } from '../src/common/middleware/requireRole';
import { newQrToken, signQrToken, verifyQrToken } from '../src/common/utils/qr';
import { verifyEsewaSignature } from '../src/modules/payments/gateways/esewa.adapter';

const validBase = {
  DATABASE_URL: 'postgresql://user:pass@localhost:5432/nepal_heritage',
};

function parseEnv(overrides: Record<string, unknown>) {
  return envSchema.safeParse({ ...validBase, ...overrides });
}

function roleError(role: UserRole | undefined, required: UserRole[]) {
  let captured: unknown;
  const req = { user: role ? { role } : undefined } as Request;
  requireRole(...required)(
    req,
    {} as Response,
    ((error?: unknown) => {
      captured = error;
    }) as NextFunction,
  );
  return captured;
}

function idempotencyError(header?: string) {
  let captured: unknown;
  const req = {
    header: (name: string) => (name === 'idempotency-key' ? header : undefined),
  } as unknown as Request;
  readIdempotencyKey(
    req,
    {} as Response,
    ((error?: unknown) => {
      captured = error;
    }) as NextFunction,
  );
  return captured;
}

describe('requireRole', () => {
  it('rejects a request with no signed-in user', () => {
    const error = roleError(undefined, ['traveler']);
    expect(error).toBeInstanceOf(AppError);
    expect((error as AppError).code).toBe('UNAUTHENTICATED');
  });

  it('lets an admin through an operator-only route', () => {
    expect(roleError('admin', ['operator'])).toBeUndefined();
  });

  it('blocks a traveler from operator and admin routes', () => {
    const error = roleError('traveler', ['operator']);
    expect((error as AppError).code).toBe('FORBIDDEN');
  });

  it('blocks an operator from admin routes', () => {
    const error = roleError('operator', ['admin']);
    expect((error as AppError).code).toBe('FORBIDDEN');
  });
});

describe('Idempotency-Key validation', () => {
  it('accepts a well-formed key', () => {
    expect(idempotencyError('booking-12345678')).toBeUndefined();
  });

  it('rejects short or unsafe keys', () => {
    expect((idempotencyError('short') as AppError).code).toBe('INVALID_IDEMPOTENCY_KEY');
    expect((idempotencyError('bad key with spaces') as AppError).code).toBe(
      'INVALID_IDEMPOTENCY_KEY',
    );
  });

  it('allows requests without a key', () => {
    expect(idempotencyError(undefined)).toBeUndefined();
  });
});

describe('QR token signing', () => {
  it('round-trips a raw token when signing is enabled', () => {
    const token = newQrToken();
    const signed = signQrToken(token);
    expect(signed.startsWith('NH1.')).toBe(true);
    expect(verifyQrToken(signed)).toBe(token);
  });

  it('rejects a tampered token or signature', () => {
    const token = newQrToken();
    const signed = signQrToken(token);
    const [, , signature] = signed.split('.');
    expect(verifyQrToken(`NH1.${newQrToken()}.${signature}`)).toBeNull();
    expect(verifyQrToken(`NH1.${token}.${'0'.repeat(64)}`)).toBeNull();
    expect(verifyQrToken(token)).toBeNull();
  });

  it('accepts only raw hex tokens when signing is disabled', () => {
    const secret = env.QR_HMAC_SECRET;
    env.QR_HMAC_SECRET = undefined;
    try {
      const token = newQrToken();
      expect(verifyQrToken(token)).toBe(token);
      expect(verifyQrToken('not-a-token')).toBeNull();
    } finally {
      env.QR_HMAC_SECRET = secret;
    }
  });
});

describe('eSewa webhook signature', () => {
  it('accepts a correctly signed payload', () => {
    const previous = env.ESEWA_SECRET;
    env.ESEWA_SECRET = 'test-esewa-secret';
    try {
      const payload = {
        total_amount: '1500.00',
        transaction_uuid: 'txn-123',
        product_code: 'EPAYTEST',
      };
      const signature = createHmac('sha256', env.ESEWA_SECRET)
        .update(
          `total_amount=${payload.total_amount},transaction_uuid=${payload.transaction_uuid},product_code=${payload.product_code}`,
        )
        .digest('base64');
      expect(verifyEsewaSignature({ ...payload, signature })).toBe(true);
      expect(verifyEsewaSignature({ ...payload, signature, total_amount: '1.00' })).toBe(false);
      expect(verifyEsewaSignature({ ...payload })).toBe(false);
    } finally {
      env.ESEWA_SECRET = previous;
    }
  });
});

describe('production environment guards', () => {
  const production = {
    NODE_ENV: 'production',
    PUBLIC_API_URL: 'https://api.nepalheritage.example/api/v1',
    CORS_ORIGINS: 'https://admin.nepalheritage.example',
    QR_HMAC_SECRET: 'a-production-secret-with-32-characters',
    STORAGE_ENDPOINT: 'https://example.r2.cloudflarestorage.com',
    STORAGE_BUCKET: 'nepal-heritage-test',
    STORAGE_ACCESS_KEY: 'test-access-key',
    STORAGE_SECRET_KEY: 'test-secret-key',
    STORAGE_PUBLIC_BASE_URL: 'https://cdn.example.com',
  };

  it('accepts a complete mock-mode production config', () => {
    expect(parseEnv(production).success).toBe(true);
  });

  it('requires a strong QR signing secret', () => {
    const result = parseEnv({ ...production, QR_HMAC_SECRET: 'too-short' });
    expect(result.success).toBe(false);
  });

  it('requires HTTPS API and CORS origins', () => {
    expect(
      parseEnv({ ...production, PUBLIC_API_URL: 'http://localhost:8080/api/v1' }).success,
    ).toBe(false);
    expect(parseEnv({ ...production, CORS_ORIGINS: 'http://localhost:5173' }).success).toBe(false);
  });

  it('requires live gateway credentials in live mode', () => {
    expect(parseEnv({ ...production, PAYMENTS_MODE: 'live' }).success).toBe(false);
    expect(
      parseEnv({
        ...production,
        PAYMENTS_MODE: 'live',
        ESEWA_MERCHANT_ID: 'EPAYTEST',
        ESEWA_SECRET: 'secret',
      }).success,
    ).toBe(true);
  });

  it('keeps production-only rules out of development', () => {
    expect(parseEnv({ NODE_ENV: 'development' }).success).toBe(true);
  });
});
