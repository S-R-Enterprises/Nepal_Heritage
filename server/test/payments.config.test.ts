import { createHmac } from 'node:crypto';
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
import {
  createEsewaAdapter,
  signIntentPayload,
} from '../src/modules/payments/gateways/esewa.adapter';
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
      STORAGE_ENDPOINT: 'https://example.r2.cloudflarestorage.com',
      STORAGE_BUCKET: 'nepal-heritage-test',
      STORAGE_ACCESS_KEY: 'test-access-key',
      STORAGE_SECRET_KEY: 'test-secret-key',
      STORAGE_PUBLIC_BASE_URL: 'https://cdn.example.com',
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

  it('requires HTTPS callback URLs when production eSewa mode is selected', () => {
    const base = {
      DATABASE_URL: 'postgresql://x:y@localhost:5432/db',
      ESEWA_MODE: 'production' as const,
      ESEWA_MERCHANT_ID: 'REAL',
      ESEWA_SECRET: 'real-secret',
      ESEWA_INTENT_SECRET: 'real-intent-secret',
    };
    expect(
      envSchema.safeParse({ ...base, PUBLIC_API_URL: 'http://api.example.com/api/v1' }).success,
    ).toBe(false);
    expect(
      envSchema.safeParse({
        ...base,
        PUBLIC_API_URL: 'https://api.example.com/api/v1',
        ESEWA_INTENT_BOOK_URL: 'http://checkout.esewa.com.np/api/client/intent/payment/book',
      }).success,
    ).toBe(false);
    expect(
      envSchema.safeParse({ ...base, PUBLIC_API_URL: 'https://api.example.com/api/v1' }).success,
    ).toBe(true);
  });

  it('treats a blank intent product code as the documented default', () => {
    const parsed = envSchema.safeParse({
      DATABASE_URL: 'postgresql://x:y@localhost:5432/db',
      ESEWA_INTENT_PRODUCT_CODE: '',
    });
    expect(parsed.success).toBe(true);
    if (parsed.success) expect(parsed.data.ESEWA_INTENT_PRODUCT_CODE).toBe('INTENT');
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

  it('books an Intent payment with the documented signed fields and deeplink', async () => {
    const fetchMock = vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true,
      json: async () => ({
        code: 'IP-201',
        data: {
          booking_id: 'VkQ=',
          correlation_id: '01KDJVQ3W2T1K9F1XE42P2ARPA',
          deeplink: 'https://rc-links.esewa.com.np/pay/VkQ=',
        },
      }),
    } as Response);

    const result = await createEsewaAdapter().initiate({ ...baseInput, flow: 'intent' });

    expect(result).toEqual({
      checkoutUrl: 'https://rc-links.esewa.com.np/pay/VkQ=',
      providerRef: 'booking-3',
      mock: false,
      gatewayBookingId: 'VkQ=',
      gatewayCorrelationId: '01KDJVQ3W2T1K9F1XE42P2ARPA',
    });
    const [url, options] = fetchMock.mock.calls[0] ?? [];
    expect(url).toBe('https://rc-checkout.esewa.com.np/api/client/intent/payment/book');
    expect((options?.headers as Record<string, string>).secret).toBe(
      'LB0REg8HUSw3MTYrI1s6JTE8Kyc6JyAqJiA3MQ==',
    );

    const body = JSON.parse(String(options?.body)) as Record<string, unknown>;
    const signedFieldNames = 'product_code,amount,transaction_uuid';
    const expectedSignature = createHmac(
      'sha256',
      'LB0REg8HUSw3MTYrI1s6JTE8Kyc6JyAqJiA3MQ==',
    )
      .update(`product_code=INTENT,amount=1500,transaction_uuid=booking-3`)
      .digest('base64');

    expect(body).toEqual({
      product_code: 'INTENT',
      amount: 1500,
      transaction_uuid: 'booking-3',
      signed_field_names: signedFieldNames,
      signature: expectedSignature,
      callback_url: 'http://localhost:8080/api/v1/payments/esewa/webhook',
      redirect_url: 'http://localhost:8080/api/v1/payments/esewa/return',
      properties: { customer_id: '5', remarks: 'Museum tickets' },
    });
    expect(signIntentPayload(body, signedFieldNames)).toBe(expectedSignature);
  });

  it('uses the hosted ePay form for the epay flow without an upstream call', async () => {
    const fetchMock = vi.spyOn(globalThis, 'fetch');
    const result = await createEsewaAdapter().initiate({ ...baseInput, flow: 'epay' });

    expect(result.checkoutUrl).toContain('/api/v1/payments/esewa/checkout/5?token=');
    expect(fetchMock).not.toHaveBeenCalled();
  });

  const intentStatusInput = {
    paymentId: 5n,
    bookingId: 3n,
    amountNpr: 1500,
    providerRef: 'intent-77',
    flow: 'intent' as const,
    gatewayBookingId: 'VkQ=',
    gatewayCorrelationId: '01KDJVQ3W2T1K9F1XE42P2ARPA',
  };

  it('checks Intent status server-side with a signed booking lookup', async () => {
    const fetchMock = vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true,
      json: async () => ({ code: 'IP-201', data: { status: 'PENDING' } }),
    } as Response);
    const adapter = createEsewaAdapter();

    const pending = await adapter.confirm(intentStatusInput);
    expect(pending.state).toBe('pending');

    fetchMock.mockResolvedValue({
      ok: true,
      json: async () => ({
        code: 'IP-201',
        data: { status: 'SUCCESS', amount: 1500, transaction_id: 'NH-5' },
      }),
    } as Response);
    const paid = await adapter.confirm(intentStatusInput);
    expect(paid.state).toBe('paid');

    const [url, options] = fetchMock.mock.calls[0] ?? [];
    expect(String(url)).toBe('https://rc-checkout.esewa.com.np/api/client/intent/payment/status');
    expect((options?.headers as Record<string, string>).secret).toBe(
      'LB0REg8HUSw3MTYrI1s6JTE8Kyc6JyAqJiA3MQ==',
    );
    const body = JSON.parse(String(options?.body)) as Record<string, unknown>;
    const signedFieldNames = 'booking_id,product_code,correlation_id';
    expect(body).toEqual({
      booking_id: 'VkQ=',
      product_code: 'INTENT',
      correlation_id: '01KDJVQ3W2T1K9F1XE42P2ARPA',
      signed_field_names: signedFieldNames,
      signature: createHmac('sha256', 'LB0REg8HUSw3MTYrI1s6JTE8Kyc6JyAqJiA3MQ==')
        .update(
          'booking_id=VkQ=,product_code=INTENT,correlation_id=01KDJVQ3W2T1K9F1XE42P2ARPA',
        )
        .digest('base64'),
    });
    expect(signIntentPayload(body, signedFieldNames)).toBe(body.signature);
  });

  it.each(['FAILED', 'CANCELED', 'REVERTED'])('maps Intent %s to failed', async (status) => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true,
      json: async () => ({ data: { status } }),
    } as Response);

    const result = await createEsewaAdapter().confirm(intentStatusInput);
    expect(result.state).toBe('failed');
  });

  it('rejects a paid amount that does not match the booking total', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true,
      json: async () => ({ data: { status: 'SUCCESS', amount: 999 } }),
    } as Response);

    const result = await createEsewaAdapter().confirm(intentStatusInput);
    expect(result.state).toBe('failed');
  });

  it('signs and posts an Intent cancel request', async () => {
    const fetchMock = vi.spyOn(globalThis, 'fetch').mockResolvedValue({
      ok: true,
      json: async () => ({ data: { status: 'CANCELED' } }),
    } as Response);

    await createEsewaAdapter().cancel?.({
      providerRef: 'intent-77',
      flow: 'intent',
      gatewayBookingId: 'VkQ=',
      gatewayCorrelationId: '01KDJVQ3W2T1K9F1XE42P2ARPA',
    });

    const [url, options] = fetchMock.mock.calls[0] ?? [];
    expect(String(url)).toBe('https://rc-checkout.esewa.com.np/api/client/intent/payment/cancel');
    const body = JSON.parse(String(options?.body)) as Record<string, unknown>;
    expect(body).toEqual({
      booking_id: 'VkQ=',
      product_code: 'INTENT',
      signed_field_names: 'booking_id,product_code',
      signature: createHmac('sha256', 'LB0REg8HUSw3MTYrI1s6JTE8Kyc6JyAqJiA3MQ==')
        .update('booking_id=VkQ=,product_code=INTENT')
        .digest('base64'),
    });
  });

  it('verifies Intent callbacks using the field order supplied by eSewa', async () => {
    const signedFieldNames = 'product_code,amount,reference_code,correlation_id,status';
    const payload = {
      product_code: 'INTENT',
      amount: 1500,
      reference_code: '000DTSM',
      correlation_id: '01KDJVQ3W2T1K9F1XE42P2ARPA',
      status: 'SUCCESS',
      signed_field_names: signedFieldNames,
    };
    const signature = signIntentPayload(payload, signedFieldNames);
    const adapter = createEsewaAdapter();

    expect(adapter.verifyWebhook?.({ ...payload, signature })).toBe(true);
    expect(adapter.verifyWebhook?.({ ...payload, signature, status: 'FAILED' })).toBe(false);
  });
});
