import { createHmac, timingSafeEqual } from 'node:crypto';
import type { Gateway } from '@prisma/client';
import { env } from '../../../config/env';
import { serviceUnavailable } from '../../../common/errors/AppError';
import { esewaSettings } from '../payments.config';
import type {
  CancelPaymentInput,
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

/** eSewa Intent wraps most responses in `data`; flatten it for local use. */
interface IntentResponse {
  code?: string;
  message?: string;
  error_message?: string;
  booking_id?: string;
  correlation_id?: string;
  deeplink?: string;
  paymentUrl?: string;
  checkoutUrl?: string;
  intentUrl?: string;
  url?: string;
  paymentRequestId?: string;
  transactionUuid?: string;
  transaction_id?: string;
  status?: string;
  state?: string;
  amount?: string | number;
  total_amount?: string | number;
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

/**
 * Intent signs only the listed fields, in the order supplied by eSewa. The same
 * helper is used for book/status/cancel requests and callback verification.
 */
export function intentSignatureMessage(
  payload: Record<string, unknown>,
  signedFieldNames: string,
): string {
  return signedFieldNames
    .split(',')
    .map((field) => field.trim())
    .filter(Boolean)
    .map((field) => `${field}=${String(payload[field] ?? '')}`)
    .join(',');
}

export function signIntentPayload(
  payload: Record<string, unknown>,
  signedFieldNames: string,
): string {
  const secret = esewaSettings().intent.secret;
  if (!secret) {
    throw serviceUnavailable('ESEWA_NOT_CONFIGURED', 'eSewa Intent is not configured yet.');
  }
  return createHmac('sha256', secret)
    .update(intentSignatureMessage(payload, signedFieldNames))
    .digest('base64');
}

function signaturesMatch(provided: string, expected: string): boolean {
  const a = Buffer.from(provided);
  const b = Buffer.from(expected);
  return a.length > 0 && a.length === b.length && timingSafeEqual(a, b);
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
  return signaturesMatch(token, expected);
}

export function verifyEsewaSignature(payload: Record<string, unknown>): boolean {
  const signedFieldNames = String(payload.signed_field_names ?? '');
  const signature = String(payload.signature ?? '');

  // Intent callbacks identify themselves with a correlation id and carry the
  // exact list of signed fields. ePay v2 keeps its fixed three-field message.
  if ((payload.correlation_id || payload.booking_id) && signedFieldNames) {
    if (!esewaSettings().intent.secret) return false;
    const expected = signIntentPayload(payload, signedFieldNames);
    return signaturesMatch(signature, expected);
  }

  const amount = String(payload.total_amount ?? '');
  const transactionUuid = String(payload.transaction_uuid ?? '');
  const code = String(payload.product_code ?? '');
  if (!amount || !transactionUuid || !code || !signature || !esewaSettings().secret) {
    return false;
  }

  return signaturesMatch(signature, signEsewaPayload(amount, transactionUuid, code));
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
  gatewayBookingId: string | null;
  gatewayCorrelationId: string | null;
}> {
  const settings = esewaSettings();
  const secret = settings.intent.secret;
  const code = settings.intent.productCode;
  if (!secret || !code) {
    throw serviceUnavailable('ESEWA_NOT_CONFIGURED', 'eSewa Intent is not configured yet.');
  }

  // Keep the same textual amount in the payload and in the signature message.
  const amount = Number(input.amountNpr.toFixed(2));
  const signedFieldNames = 'product_code,amount,transaction_uuid';
  const signedPayload = {
    product_code: code,
    amount,
    transaction_uuid: input.providerRef,
  };
  const body = {
    ...signedPayload,
    signed_field_names: signedFieldNames,
    signature: signIntentPayload(signedPayload, signedFieldNames),
    callback_url: `${env.PUBLIC_API_URL}/payments/esewa/webhook`,
    redirect_url: `${env.PUBLIC_API_URL}/payments/esewa/return`,
    properties: {
      customer_id: input.paymentId.toString(),
      remarks: input.description,
    },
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
  const checkoutUrl = result.deeplink ?? result.paymentUrl ?? result.checkoutUrl ?? result.url;
  if (!response.ok || !checkoutUrl) {
    throw serviceUnavailable(
      'ESEWA_INTENT_BOOK_FAILED',
      result.error_message ?? 'eSewa did not start the payment.',
    );
  }

  return {
    checkoutUrl: String(checkoutUrl),
    // The provider ref remains our transaction_uuid so ePay and Intent share
    // one internal reference. The gateway ids are stored separately.
    providerRef: input.providerRef,
    gatewayBookingId: result.booking_id ? String(result.booking_id) : null,
    gatewayCorrelationId: result.correlation_id ? String(result.correlation_id) : null,
  };
}

interface IntentLookupInput {
  providerRef: string | null;
  amountNpr: number;
  gatewayBookingId?: string | null;
  gatewayCorrelationId?: string | null;
}

async function lookupEsewaIntent(input: IntentLookupInput): Promise<LookupPaymentResult> {
  const settings = esewaSettings();
  const code = settings.intent.productCode;
  if (!code || !settings.intent.secret) {
    throw serviceUnavailable('ESEWA_NOT_CONFIGURED', 'eSewa Intent is not configured yet.');
  }

  if (!input.gatewayBookingId || !input.gatewayCorrelationId) {
    return {
      state: 'pending',
      providerRef: input.providerRef ?? '',
      amountNpr: null,
      raw: { message: 'Missing eSewa Intent booking or correlation id.' },
    };
  }

  const signedFieldNames = 'booking_id,product_code,correlation_id';
  const signedPayload = {
    booking_id: input.gatewayBookingId,
    product_code: code,
    correlation_id: input.gatewayCorrelationId,
  };
  const body = {
    ...signedPayload,
    signed_field_names: signedFieldNames,
    signature: signIntentPayload(signedPayload, signedFieldNames),
  };

  let response: Response;
  try {
    response = await fetch(settings.intent.statusUrl, {
      method: 'POST',
      headers: intentHeaders(),
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(15_000),
    });
  } catch (error) {
    return {
      state: 'pending',
      providerRef: input.providerRef ?? '',
      amountNpr: null,
      raw: { error: (error as Error).message },
    };
  }

  const raw = await readIntentResponse(response);
  const status = String(raw.status ?? raw.state ?? '').toUpperCase();
  const reported = Number(raw.amount ?? raw.total_amount);
  const paidAmount = Number.isFinite(reported) && reported > 0 ? reported : null;

  if (status === 'SUCCESS') {
    if (paidAmount !== null && Math.abs(paidAmount - input.amountNpr) > 0.01) {
      return {
        state: 'failed',
        providerRef: input.providerRef ?? '',
        amountNpr: paidAmount,
        raw: { message: 'Paid amount does not match the booking total.', raw },
      };
    }
    return {
      state: 'paid',
      providerRef: raw.transaction_id ? String(raw.transaction_id) : (input.providerRef ?? ''),
      amountNpr: paidAmount,
      raw,
    };
  }

  if (['FAILED', 'CANCELED', 'CANCELLED', 'REVERTED'].includes(status)) {
    return {
      state: 'failed',
      providerRef: input.providerRef ?? '',
      amountNpr: paidAmount,
      raw,
    };
  }

  // BOOKED, PENDING and any unknown state must never be treated as paid.
  return {
    state: 'pending',
    providerRef: input.providerRef ?? '',
    amountNpr: paidAmount,
    raw,
  };
}

/** Cancels an Intent authorisation. Used when completion fails on our side. */
export async function cancelEsewaIntent(input: string | null | CancelPaymentInput): Promise<void> {
  const payment = typeof input === 'object' && input !== null ? input : { providerRef: input };
  const bookingId = payment.gatewayBookingId;
  if (!bookingId) return;

  const settings = esewaSettings();
  const code = settings.intent.productCode;
  if (!settings.intent.secret || !code) return;

  const signedFieldNames = 'booking_id,product_code';
  const signedPayload = { booking_id: bookingId, product_code: code };
  const body = {
    ...signedPayload,
    signed_field_names: signedFieldNames,
    signature: signIntentPayload(signedPayload, signedFieldNames),
  };

  try {
    await fetch(settings.intent.cancelUrl, {
      method: 'POST',
      headers: intentHeaders(),
      body: JSON.stringify(body),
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
          ? await lookupEsewaIntent(input)
          : await lookupEsewa(input.providerRef, input.amountNpr);
      return { state: result.state, providerRef: result.providerRef, raw: result.raw };
    },
    async lookup(input: LookupPaymentInput): Promise<LookupPaymentResult> {
      return input.flow === 'intent'
        ? lookupEsewaIntent(input)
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
    async cancel(input: string | null | CancelPaymentInput): Promise<void> {
      await cancelEsewaIntent(input);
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
