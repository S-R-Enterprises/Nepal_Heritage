import { createHmac, timingSafeEqual } from 'node:crypto';
import type { Gateway } from '@prisma/client';
import { env } from '../../../config/env';
import { serviceUnavailable } from '../../../common/errors/AppError';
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

function productCode(): string {
  if (!env.ESEWA_MERCHANT_ID || !env.ESEWA_SECRET) {
    throw serviceUnavailable(
      'ESEWA_NOT_CONFIGURED',
      'eSewa is not configured on this server yet.',
    );
  }
  return env.ESEWA_MERCHANT_ID;
}

function amountString(amount: number): string {
  return amount.toFixed(2);
}

function signatureMessage(amount: string, transactionUuid: string, code: string): string {
  return `total_amount=${amount},transaction_uuid=${transactionUuid},product_code=${code}`;
}

export function signEsewaPayload(
  amount: string,
  transactionUuid: string,
  code: string,
): string {
  return createHmac('sha256', env.ESEWA_SECRET ?? '')
    .update(signatureMessage(amount, transactionUuid, code))
    .digest('base64');
}

export function checkoutToken(paymentId: bigint): string {
  const secret = env.ESEWA_SECRET ?? env.QR_HMAC_SECRET;
  if (!secret) {
    throw serviceUnavailable(
      'ESEWA_NOT_CONFIGURED',
      'eSewa is not configured on this server yet.',
    );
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
  if (!amount || !transactionUuid || !code || !signature || !env.ESEWA_SECRET) {
    return false;
  }

  const expected = signEsewaPayload(amount, transactionUuid, code);
  const a = Buffer.from(signature);
  const b = Buffer.from(expected);
  return a.length === b.length && timingSafeEqual(a, b);
}

export function createEsewaAdapter(): GatewayAdapter {
  return {
    gateway: 'esewa' as Gateway,
    async initiate(input: InitiatePaymentInput): Promise<InitiatePaymentResult> {
      productCode();
      const token = checkoutToken(input.paymentId);
      return {
        checkoutUrl: `${env.PUBLIC_API_URL}/payments/esewa/checkout/${input.paymentId}?token=${token}`,
        providerRef: input.providerRef,
        mock: false,
      };
    },
    async confirm(input: ConfirmPaymentInput): Promise<ConfirmPaymentResult> {
      const result = await lookupEsewa(input.providerRef, input.amountNpr);
      if (result.state === 'paid') {
        return { state: 'paid', providerRef: result.providerRef, raw: result.raw };
      }
      if (result.state === 'failed') {
        return { state: 'failed', providerRef: result.providerRef, raw: result.raw };
      }
      return { state: 'pending', providerRef: result.providerRef, raw: result.raw };
    },
    async lookup(input: LookupPaymentInput): Promise<LookupPaymentResult> {
      return lookupEsewa(input.providerRef, input.amountNpr);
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

  const url = new URL(env.ESEWA_STATUS_URL);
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
