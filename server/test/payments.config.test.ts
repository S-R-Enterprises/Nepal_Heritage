import type { Request, Response } from 'express';
import type { RequestHandler } from 'express';
import { beforeEach, describe, expect, it, vi } from 'vitest';

const { mockEnv } = vi.hoisted(() => ({
  mockEnv: {
    NODE_ENV: 'test',
    PAYMENTS_MODE: 'live',
    PUBLIC_API_URL: 'http://localhost:8080/api/v1',
    ESEWA_MODE: 'test',
    ESEWA_DEFAULT_FLOW: 'intent',
    ESEWA_MERCHANT_ID: undefined,
    ESEWA_SECRET: undefined,
    ESEWA_FORM_URL: undefined,
    ESEWA_STATUS_URL: undefined,
    ESEWA_INTENT_BOOK_URL: undefined,
    ESEWA_INTENT_STATUS_URL: undefined,
    ESEWA_INTENT_CANCEL_URL: undefined,
    ESEWA_INTENT_PRODUCT_CODE: undefined,
    ESEWA_INTENT_SECRET: undefined,
    QR_HMAC_SECRET: 'test-qr-secret-with-at-least-32-chars',
    KHALTI_SECRET_KEY: 'khalti-secret-for-tests',
  } as Record<string, unknown>,
}));

vi.mock('../src/config/env', () => ({
  env: mockEnv,
  isProduction: false,
  corsOrigins: [],
}));

vi.mock('../src/modules/payments/payments.service', () => ({
  initiatePayment: vi.fn(),
}));

import { envSchema } from '../src/config/envSchema';
import { config, initiate } from '../src/modules/payments/payments.controller';
import {
  esewaSettingsFrom,
  paymentConfigFrom,
  type PaymentConfigView,
} from '../src/modules/payments/payments.config';
import { paymentInitiateSchema } from '../src/modules/payments/payments.schemas';
import { createEsewaAdapter } from '../src/modules/payments/gateways/esewa.adapter';
import { initiatePayment } from '../src/modules/payments/payments.service';

const USER = {
  id: 2n,
  firebaseUid: 'uid-2',
  name: 'Rohan',
  email: 'rohan@example.com',
  role: 'traveler' as const,
  countryCode: 'NP',
  language: 'en' as const,
  nickname: 'rohan',
  leaderboardOptIn: false,
  totalXp: 10,
  levelNo: 1,
};

function source(overrides: Partial<Record<string, unknown>> = {}) {
  return { ...mockEnv, ...overrides } as never;
}

async function invoke(handler: RequestHandler, req: Request) {
  const res = {
    json: vi.fn(),
    status: vi.fn().mockReturnThis(),
    send: vi.fn(),
  } as unknown as Response;
  const next = vi.fn();
  handler(req, res, next);
  await vi.waitFor(() => expect(res.json).toHaveBeenCalled());
  expect(next).not.toHaveBeenCalled();
  return (res.json as ReturnType<typeof vi.fn>).mock.calls[0]?.[0] as Record<string, unknown>;
}

beforeEach(() => {
  vi.resetAllMocks();
  mockEnv.ESEWA_MODE = 'test';
  mockEnv.ESEWA_DEFAULT_FLOW = 'intent';
  mockEnv.ESEWA_MERCHANT_ID = undefined;
  mockEnv.ESEWA_SECRET = undefined;
  mockEnv.ESEWA_FORM_URL = undefined;
  mockEnv.ESEWA_STATUS_URL = undefined;
  mockEnv.ESEWA_INTENT_BOOK_URL = undefined;
  mockEnv.ESEWA_INTENT_STATUS_URL = undefined;
  mockEnv.ESEWA_INTENT_CANCEL_URL = undefined;
  mockEnv.ESEWA_INTENT_PRODUCT_CODE = undefined;
  mockEnv.ESEWA_INTENT_SECRET = undefined;
});

describe('developer-mode configuration', () => {
  it('publishes only safe flags — no credentials', () => {
    const view: PaymentConfigView = paymentConfigFrom(source());
    expect(view).toEqual({ paymentsMode: 'live', esewaMode: 'test', defaultFlow: 'intent' });
    // `intent` is a safe flag value; assert only that no credential leaked.
    expect(JSON.stringify(view)).not.toMatch(/EPAYTEST|8gBm|LB0REg8|ESEWA_/i);
  });

  it('uses eSewa test credentials and rc-* URLs by default', () => {
    const settings = esewaSettingsFrom(source());
    expect(settings.merchantId).toBe('EPAYTEST');
    expect(settings.secret).toBe('8gBm/:&EnhH.1/q');
    expect(settings.formUrl).toBe('https://rc-epay.esewa.com.np/api/epay/main/v2/form');
    expect(settings.statusUrl).toBe('https://rc.esewa.com.np/api/epay/transaction/status/');
    expect(settings.intent).toMatchObject({
      bookUrl: 'https://rc-checkout.esewa.com.np/api/client/intent/payment/book',
      statusUrl: 'https://rc-checkout.esewa.com.np/api/client/intent/payment/status',
      cancelUrl: 'https://rc-checkout.esewa.com.np/api/client/intent/payment/cancel',
      productCode: 'INTENT',
      secret: 'LB0REg8HUSw3MTYrI1s6JTE8Kyc6JyAqJiA3MQ==',
    });
  });

  it('uses production URLs and never injects test credentials in production mode', () => {
    const settings = esewaSettingsFrom(
      source({ ESEWA_MODE: 'production', ESEWA_MERCHANT_ID: 'REALMERCHANT', ESEWA_SECRET: 'real' }),
    );
    expect(settings.formUrl).toBe('https://epay.esewa.com.np/api/epay/main/v2/form');
    expect(settings.intent.bookUrl).toBe(
      'https://checkout.esewa.com.np/api/client/intent/payment/book',
    );
    expect(settings.merchantId).toBe('REALMERCHANT');
    expect(settings.intent.productCode).toBeUndefined();
    expect(settings.intent.secret).toBeUndefined();
  });

  it('explicit overrides win over mode defaults', () => {
    const settings = esewaSettingsFrom(
      source({
        ESEWA_MERCHANT_ID: 'CUSTOM',
        ESEWA_SECRET: 'custom-secret',
        ESEWA_INTENT_BOOK_URL: 'https://custom.example/book',
      }),
    );
    expect(settings.merchantId).toBe('CUSTOM');
    expect(settings.intent.bookUrl).toBe('https://custom.example/book');
  });

  it('requires an explicit intent secret for live production intent payments', () => {
    const base = {
      NODE_ENV: 'production',
      DATABASE_URL: 'postgresql://x:y@localhost:5432/db',
      PUBLIC_API_URL: 'https://api.example.com/api/v1',
      CORS_ORIGINS: 'https://app.example.com',
      QR_HMAC_SECRET: 'a-32-char-minimum-secret-for-tests',
      PAYMENTS_MODE: 'live',
      ESEWA_MODE: 'production',
      ESEWA_DEFAULT_FLOW: 'intent',
      ESEWA_MERCHANT_ID: 'REAL',
      ESEWA_SECRET: 'real-secret',
    };
    expect(envSchema.safeParse(base).success).toBe(false);
    expect(envSchema.safeParse({ ...base, ESEWA_INTENT_SECRET: 'real-intent-secret' }).success).toBe(
      true,
    );
  });
});

describe('payment initiation flow', () => {
  it('accepts an optional flow and rejects unknown values', () => {
    expect(paymentInitiateSchema.parse({ bookingId: '5' }).flow).toBeUndefined();
    expect(paymentInitiateSchema.parse({ bookingId: '5', flow: 'epay' }).flow).toBe('epay');
    expect(() => paymentInitiateSchema.parse({ bookingId: '5', flow: 'upi' })).toThrow();
  });

  it('serves /payments/config in both flat and data-wrapped form', async () => {
    const body = await invoke(config, {} as Request);
    expect(body).toMatchObject({
      paymentsMode: 'live',
      esewaMode: 'test',
      defaultFlow: 'intent',
    });
    expect(body.data).toEqual({
      paymentsMode: 'live',
      esewaMode: 'test',
      defaultFlow: 'intent',
    });
  });

  it('forwards an explicit flow from the initiate request', async () => {
    vi.mocked(initiatePayment).mockResolvedValue({
      payment: { id: 1n },
      checkoutUrl: null,
      mock: true,
      reused: false,
    });
    const req = {
      user: USER,
      params: { gateway: 'esewa' },
      body: { bookingId: 5n, flow: 'epay' },
    } as unknown as Request;

    const body = await invoke(
      initiate,
      Object.assign(req, { idempotencyKey: 'idem-1' }) as Request,
    );

    expect(initiatePayment).toHaveBeenCalledWith(USER, 'esewa', 5n, 'idem-1', 'epay');
    expect(body.data).toMatchObject({ mock: true, reused: false });
  });
});

describe('eSewa adapter flows', () => {
  const baseInput = {
    paymentId: 5n,
    bookingId: 3n,
    providerRef: 'booking-3',
    amountNpr: 1500,
    idempotencyKey: 'idem-1',
    description: 'Museum tickets',
    customerName: 'Rohan',
    customerEmail: 'rohan@example.com',
  };

  it('books an Intent payment at the test URL with the developer secret header', async () => {
    const fetchMock = vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true,
      json: async () => ({
        paymentUrl: 'https://rc-checkout.esewa.com.np/pay/x',
        paymentRequestId: 'intent-77',
      }),
    } as Response);

    const result = await createEsewaAdapter().initiate({ ...baseInput, flow: 'intent' });

    expect(result).toMatchObject({
      checkoutUrl: 'https://rc-checkout.esewa.com.np/pay/x',
      providerRef: 'intent-77',
      mock: false,
    });
    const [url, options] = fetchMock.mock.calls[0] ?? [];
    expect(url).toBe('https://rc-checkout.esewa.com.np/api/client/intent/payment/book');
    expect((options?.headers as Record<string, string>).secret).toBe(
      'LB0REg8HUSw3MTYrI1s6JTE8Kyc6JyAqJiA3MQ==',
    );
    expect(JSON.parse(String(options?.body))).toMatchObject({
      paymentRequestId: 'booking-3',
      productCode: 'INTENT',
      uxMode: 'HOSTED',
    });
  });

  it('uses the hosted ePay form for the epay flow without an upstream call', async () => {
    const fetchMock = vi.spyOn(globalThis, 'fetch');
    const result = await createEsewaAdapter().initiate({ ...baseInput, flow: 'epay' });

    expect(result.checkoutUrl).toContain('/api/v1/payments/esewa/checkout/5?token=');
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('verifies Intent status server-side and never trusts a redirect as success', async () => {
    const fetchMock = vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true,
      json: async () => ({ status: 'PENDING' }),
    } as Response);
    const adapter = createEsewaAdapter();

    const pending = await adapter.confirm({
      paymentId: 5n,
      bookingId: 3n,
      amountNpr: 1500,
      providerRef: 'intent-77',
      flow: 'intent',
    });
    expect(pending.state).toBe('pending');

    fetchMock.mockResolvedValue({
      ok: true,
      json: async () => ({ status: 'COMPLETE', total_amount: '1500.00' }),
    } as Response);
    const paid = await adapter.confirm({
      paymentId: 5n,
      bookingId: 3n,
      amountNpr: 1500,
      providerRef: 'intent-77',
      flow: 'intent',
    });
    expect(paid.state).toBe('paid');

    const [url, options] = fetchMock.mock.calls[0] ?? [];
    expect(String(url)).toContain('https://rc-checkout.esewa.com.np/api/client/intent/payment/status');
    expect((options?.headers as Record<string, string>).secret).toBe(
      'LB0REg8HUSw3MTYrI1s6JTE8Kyc6JyAqJiA3MQ==',
    );
  });

  it('rejects a paid amount that does not match the booking total', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true,
      json: async () => ({ status: 'COMPLETE', total_amount: '999.00' }),
    } as Response);

    const result = await createEsewaAdapter().confirm({
      paymentId: 5n,
      bookingId: 3n,
      amountNpr: 1500,
      providerRef: 'intent-77',
      flow: 'intent',
    });
    expect(result.state).toBe('failed');
  });
});
