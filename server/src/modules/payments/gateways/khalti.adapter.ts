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

interface KhaltiInitiateResponse {
  pidx?: string;
  payment_url?: string;
  detail?: string;
}

interface KhaltiLookupResponse {
  pidx?: string;
  total_amount?: number;
  status?: string;
  transaction_id?: string | null;
  detail?: string;
}

function requireKey(): string {
  if (!env.KHALTI_SECRET_KEY) {
    throw serviceUnavailable(
      'KHALTI_NOT_CONFIGURED',
      'Khalti is not configured on this server yet.',
    );
  }
  return env.KHALTI_SECRET_KEY;
}

async function khaltiCall<T>(path: string, body: unknown): Promise<T> {
  const response = await fetch(`${env.KHALTI_BASE_URL}${path}`, {
    method: 'POST',
    headers: {
      Authorization: `key ${requireKey()}`,
      'Content-Type': 'application/json',
      Accept: 'application/json',
    },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(20_000),
  });

  const payload = (await response.json().catch(() => ({}))) as T & { detail?: string };
  if (!response.ok) {
    throw serviceUnavailable(
      'KHALTI_ERROR',
      payload.detail ?? 'Khalti did not accept the payment request.',
    );
  }
  return payload;
}

export function createKhaltiAdapter(): GatewayAdapter {
  return {
    gateway: 'khalti' as Gateway,
    async initiate(input: InitiatePaymentInput): Promise<InitiatePaymentResult> {
      const payload = await khaltiCall<KhaltiInitiateResponse>('/epayment/initiate/', {
        return_url: `${env.PUBLIC_API_URL}/payments/khalti/return`,
        website_url: env.PUBLIC_API_URL,
        amount: Math.round(input.amountNpr * 100), // paisa
        purchase_order_id: input.bookingId.toString(),
        purchase_order_name: input.description,
        customer_info: {
          name: input.customerName ?? 'Traveller',
          email: input.customerEmail ?? 'traveller@example.com',
        },
      });

      if (!payload.pidx || !payload.payment_url) {
        throw serviceUnavailable('KHALTI_ERROR', 'Khalti did not return a checkout URL.');
      }

      return {
        checkoutUrl: payload.payment_url,
        providerRef: payload.pidx,
        mock: false,
      };
    },
    async confirm(input: ConfirmPaymentInput): Promise<ConfirmPaymentResult> {
      const result = await lookupKhalti(input.providerRef, input.amountNpr);
      if (result.state === 'paid') {
        return { state: 'paid', providerRef: result.providerRef, raw: result.raw };
      }
      if (result.state === 'failed') {
        return { state: 'failed', providerRef: result.providerRef, raw: result.raw };
      }
      return { state: 'pending', providerRef: result.providerRef, raw: result.raw };
    },
    async lookup(input: LookupPaymentInput): Promise<LookupPaymentResult> {
      return lookupKhalti(input.providerRef, input.amountNpr);
    },
    async refund(): Promise<RefundPaymentResult> {
      // Merchant refunds are issued from the Khalti merchant dashboard until a
      // merchant account with refund permissions is provisioned.
      throw serviceUnavailable(
        'KHALTI_REFUND_UNSUPPORTED',
        'Khalti refunds must be issued from the Khalti merchant panel.',
      );
    },
    // Khalti webhooks are trusted only after an authenticated lookup call, which
    // confirm() performs, so a payload signature is not required here.
    verifyWebhook(): boolean {
      return true;
    },
  };
}

async function lookupKhalti(
  providerRef: string | null,
  amountNpr: number,
): Promise<LookupPaymentResult> {
  if (!providerRef) {
    return {
      state: 'pending',
      providerRef: '',
      amountNpr: null,
      raw: { message: 'Missing pidx' },
    };
  }

  let raw: KhaltiLookupResponse;
  try {
    raw = await khaltiCall<KhaltiLookupResponse>('/epayment/lookup/', {
      pidx: providerRef,
    });
  } catch (error) {
    return {
      state: 'pending',
      providerRef,
      amountNpr: null,
      raw: { error: (error as Error).message },
    };
  }

  const status = (raw.status ?? '').toLowerCase();
  const reported = Number(raw.total_amount) / 100;
  const paidAmount = Number.isFinite(reported) ? reported : null;

  if (status === 'completed') {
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
      providerRef: raw.transaction_id ?? providerRef,
      amountNpr: paidAmount,
      raw,
    };
  }

  if (['expired', 'user canceled', 'canceled'].includes(status)) {
    return { state: 'failed', providerRef, amountNpr: paidAmount, raw };
  }

  return { state: 'pending', providerRef, amountNpr: paidAmount, raw };
}
