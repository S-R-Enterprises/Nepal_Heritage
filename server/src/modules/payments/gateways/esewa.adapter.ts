import { createHmac, timingSafeEqual } from 'node:crypto';
import type { Gateway } from '@prisma/client';
import { env } from '../../../config/env';
import { serviceUnavailable } from '../../../common/errors/AppError';
import { esewaSettings } from '../payments.config';
import type {
  ConfirmPaymentInput,
  ConfirmPaymentResult,
  GatewayAdapter,
  InitiatePaymentInput,
  InitiatePaymentResult,
  LookupPaymentInput,
  LookupPaymentResult,
  RefundPaymentResult,
} from './gateway.interface';

interface EsewaStatusResponse {
  product_code?: string;
  transaction_uuid?: string;
  total_amount?: string | number;
  status?: string;
  ref_id?: string | null;
}

interface IntentResponse {
  paymentUrl?: string;
  checkoutUrl?: string;
  intentUrl?: string;
  url?: string;
  paymentRequestId?: string;
  transactionUuid?: string;
  status?: string;
  state?: string;
  total_amount?: string | number;
  amount?: string | number;
  data?: IntentResponse;
}

function productCode(): string {
  const settings = esewaSettings();
  if (!settings.merchantId || !settings.secret) {
    throw serviceUnavailable('ESEWA_NOT_CONFIGURED', 'eSewa is not configured on this server yet.');
  }
  return settings.merchantId;
}

function amountString(amount: number): string {
  return amount.toFixed(2);
}

function signatureMessage(amount: string, transactionUuid: string, code: string): string {
  return `total_amount=${amount},transaction_uuid=${transactionUuid},product_code=${code}`;
}

export function signEsewaPayload(amount: string, transactionUuid: string, code: string): string {
  return createHmac('sha256', esewaSettings().secret ?? '')
    .update(signatureMessage(amount, transactionUuid, code))
    .digest('base64');
}

export function checkoutToken(paymentId: bigint): string {
  const secret = esewaSettings().secret ?? env.QR_HMAC_SECRET;
  if (!secret) {
    throw serviceUnavailable('ESEWA_NOT_CONFIGURED', 'eSewa is not configured on this server yet.');
  }
  return createHmac('sha256', secret).update(`checkout:${paymentId}`).digest('hex');
}

export function verifyCheckoutToken(paymentId: bigint, token: string | undefined): boolean {
  if (!token) return false;
  const expected = checkoutToken(paymentId);
  const a = Buffer.from(token, 'hex');
  const b = Buffer.from(expected, 'hex');
  return a.length === b.length && timingSafeEqual(a, b);
}

export function verifyEsewaSignature(payload: Record<string, unknown>): boolean {
  const amount = String(payload.total_amount ?? '');
  const transactionUuid = String(payload.transaction_uuid ?? '');
  const code = String(payload.product_code ?? '');
  const signature = String(payload.signature ?? '');
  if (!amount || !transactionUuid || !code || !signature || !esewaSettings().secret) {
    return false;
  }

  const expected = signEsewaPayload(amount, transactionUuid, code);
  const a = Buffer.from(signature);
  const b = Buffer.from(expected);
  return a.length === b.length && timingSafeEqual(a, b);
}

/** eSewa's Intent API expects the developer secret in a `secret` header. */
function intentHeaders(): Record<string, string> {
  const secret = esewaSettings().intent.secret;
  if (!secret) {
    throw serviceUnavailable('ESEWA_NOT_CONFIGURED', 'eSewa Intent is not configured yet.');
  }
  return { 'Content-Type': 'application/json', Accept: 'application/json', secret };
}

async function readIntentResponse(response: Response): Promise<IntentResponse> {
  const raw = (await response.json().catch(() => ({}))) as IntentResponse;
  return { ...raw, ...(raw.data ?? {}) };
}

async function bookIntentPayment(input: InitiatePaymentInput): Promise<{
  checkoutUrl: string;
  providerRef: string;
}> {
  const settings = esewaSettings();
  const secret = settings.intent.secret;
  const code = settings.intent.productCode;
  if (!secret || !code) {
    throw serviceUnavailable('ESEWA_NOT_CONFIGURED', 'eSewa Intent is not configured yet.');
  }

  const successUrl = `${env.PUBLIC_API_URL}/payments/esewa/return?status=success`;
  const failureUrl = `${env.PUBLIC_API_URL}/payments/esewa/return?status=failure`;
  const body = {
    amount: amountString(input.amountNpr),
    productCode: code,
    productName: input.description,
    merchantName: 'Nepal Heritage',
    paymentRequestId: input.providerRef,
    externalId: input.providerRef,
    uxMode: 'HOSTED',
    customer: {
      name: input.customerName ?? 'Traveller',
      email: input.customerEmail ?? '',
    },
    returnUrl: successUrl,
    cancelUrl: failureUrl,
  };

  let response: Response;
  try {
    response = await fetch(settings.intent.bookUrl, {
      method: 'POST',
      headers: intentHeaders(),
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(15_000),
    });
  } catch (error) {
    throw serviceUnavailable(
      'ESEWA_INTENT_UNAVAILABLE',
      `Could not start eSewa Intent payment: ${(error as Error).message}`,
    );
  }

  const result = await readIntentResponse(response);
  const checkoutUrl = result.paymentUrl ?? result.checkoutUrl ?? result.intentUrl ?? result.url;
  if (!response.ok || !checkoutUrl) {
    throw serviceUnavailable('ESEWA_INTENT_BOOK_FAILED', 'eSewa did not start the payment.');
  }
  return {
    checkoutUrl: String(checkoutUrl),
    providerRef: result.paymentRequestId ?? result.transactionUuid ?? input.providerRef,
  };
}

/** Cancels an Intent authorisation. Used when completion fails on our side. */
export async function cancelEsewaIntent(providerRef: string | null): Promise<void> {
  if (!providerRef) return;
  const settings = esewaSettings();
  const code = settings.intent.productCode;
  if (!settings.intent.secret || !code) return;

  const url = new URL(settings.intent.cancelUrl);
  url.searchParams.set('productCode', code);
  url.searchParams.set('paymentRequestId', providerRef);
  try {
    await fetch(url, {
      method: 'POST',
      headers: intentHeaders(),
      body: JSON.stringify({ productCode: code, paymentRequestId: providerRef }),
      signal: AbortSignal.timeout(15_000),
    });
  } catch {
    // Cancellation is best effort; the gateway expires abandoned requests.
  }
}

export function createEsewaAdapter(): GatewayAdapter {
  return {
    gateway: 'esewa' as Gateway,
    async initiate(input: InitiatePaymentInput): Promise<InitiatePaymentResult> {
      productCode();
      if (input.flow === 'intent') {
        const result = await bookIntentPayment(input);
        return { ...result, mock: false };
      }
      const token = checkoutToken(input.paymentId);
      return {
        checkoutUrl: `${env.PUBLIC_API_URL}/payments/esewa/checkout/${input.paymentId}?token=${token}`,
        providerRef: input.providerRef,
        mock: false,
      };
    },
    async confirm(input: ConfirmPaymentInput): Promise<ConfirmPaymentResult> {
      const result =
        input.flow === 'intent'
          ? await lookupEsewaIntent(input.providerRef, input.amountNpr)
          : await lookupEsewa(input.providerRef, input.amountNpr);
      if (result.state === 'paid') {
        return { state: 'paid', providerRef: result.providerRef, raw: result.raw };
      }
      if (result.state === 'failed') {
        return { state: 'failed', providerRef: result.providerRef, raw: result.raw };
      }
      return { state: 'pending', providerRef: result.providerRef, raw: result.raw };
    },
    async lookup(input: LookupPaymentInput): Promise<LookupPaymentResult> {
      return input.flow === 'intent'
        ? lookupEsewaIntent(input.providerRef, input.amountNpr)
        : lookupEsewa(input.providerRef, input.amountNpr);
    },
    async refund(): Promise<RefundPaymentResult> {
      // eSewa does not expose a merchant refund API for ePay v2. Refunds are
      // issued from the eSewa merchant panel and then marked here by an admin.
      throw serviceUnavailable(
        'ESEWA_REFUND_UNSUPPORTED',
        'eSewa refunds must be issued from the eSewa merchant panel.',
      );
    },
    verifyWebhook(payload: Record<string, unknown>): boolean {
      return verifyEsewaSignature(payload);
    },
    async cancel(providerRef: string | null): Promise<void> {
      await cancelEsewaIntent(providerRef);
    },
  };
}

async function lookupEsewa(
  providerRef: string | null,
  amountNpr: number,
): Promise<LookupPaymentResult> {
  const code = productCode();
  if (!providerRef) {
    return {
      state: 'pending',
      providerRef: '',
      amountNpr: null,
      raw: { message: 'Missing transaction id' },
    };
  }

  const url = new URL(esewaSettings().statusUrl);
  url.searchParams.set('product_code', code);
  url.searchParams.set('total_amount', amountString(amountNpr));
  url.searchParams.set('transaction_uuid', providerRef);

  let response: Response;
  try {
    response = await fetch(url, {
      headers: { Accept: 'application/json' },
      signal: AbortSignal.timeout(15_000),
    });
  } catch (error) {
    return {
      state: 'pending',
      providerRef,
      amountNpr: null,
      raw: { error: (error as Error).message },
    };
  }

  const raw = (await response.json().catch(() => ({}))) as EsewaStatusResponse;
  const status = (raw.status ?? '').toUpperCase();
  const reported = Number(raw.total_amount);
  const paidAmount = Number.isFinite(reported) ? reported : null;

  if (status === 'COMPLETE') {
    if (paidAmount === null || Math.abs(paidAmount - amountNpr) > 0.01) {
      return {
        state: 'failed',
        providerRef,
        amountNpr: paidAmount,
        raw: { message: 'Paid amount does not match the booking total.', raw },
      };
    }
    return {
      state: 'paid',
      providerRef: raw.transaction_uuid ?? providerRef,
      amountNpr: paidAmount,
      raw,
    };
  }

  if (['CANCELED', 'FULL_REFUND', 'NOT_FOUND'].includes(status)) {
    return { state: 'failed', providerRef, amountNpr: paidAmount, raw };
  }

  return { state: 'pending', providerRef, amountNpr: paidAmount, raw };
}

/**
 * Intent status is read from the gateway every time. An app redirect is never
 * accepted as proof of payment.
 */
async function lookupEsewaIntent(
  providerRef: string | null,
  amountNpr: number,
): Promise<LookupPaymentResult> {
  const settings = esewaSettings();
  const code = settings.intent.productCode;
  if (!code || !settings.intent.secret) {
    throw serviceUnavailable('ESEWA_NOT_CONFIGURED', 'eSewa Intent is not configured yet.');
  }
  if (!providerRef) {
    return {
      state: 'pending',
      providerRef: '',
      amountNpr: null,
      raw: { message: 'Missing payment request id' },
    };
  }

  const url = new URL(settings.intent.statusUrl);
  url.searchParams.set('productCode', code);
  url.searchParams.set('paymentRequestId', providerRef);

  let response: Response;
  try {
    response = await fetch(url, {
      headers: intentHeaders(),
      signal: AbortSignal.timeout(15_000),
    });
  } catch (error) {
    return {
      state: 'pending',
      providerRef,
      amountNpr: null,
      raw: { error: (error as Error).message },
    };
  }

  const raw = await readIntentResponse(response);
  const status = String(raw.status ?? raw.state ?? '').toUpperCase();
  const reported = Number(raw.total_amount ?? raw.amount);
  const paidAmount = Number.isFinite(reported) && reported > 0 ? reported : null;

  if (['COMPLETE', 'COMPLETED', 'PAID', 'SUCCESS'].includes(status)) {
    if (paidAmount !== null && Math.abs(paidAmount - amountNpr) > 0.01) {
      return {
        state: 'failed',
        providerRef,
        amountNpr: paidAmount,
        raw: { message: 'Paid amount does not match the booking total.', raw },
      };
    }
    return { state: 'paid', providerRef, amountNpr: paidAmount, raw };
  }
  if (['CANCELED', 'CANCELLED', 'FAILED', 'EXPIRED', 'NOT_FOUND'].includes(status)) {
    return { state: 'failed', providerRef, amountNpr: paidAmount, raw };
  }
  return { state: 'pending', providerRef, amountNpr: paidAmount, raw };
}
