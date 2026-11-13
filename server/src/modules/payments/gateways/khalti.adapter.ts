import type { Gateway } from '@prisma/client';
import { env } from '../../../config/env';
import { serviceUnavailable } from '../../../common/errors/AppError';
import type {
  ConfirmPaymentInput,
  ConfirmPaymentResult,
  GatewayAdapter,
  InitiatePaymentInput,
  InitiatePaymentResult,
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
      if (!input.providerRef) {
        return { state: 'pending', providerRef: '', raw: { message: 'Missing pidx' } };
      }

      let raw: KhaltiLookupResponse;
      try {
        raw = await khaltiCall<KhaltiLookupResponse>('/epayment/lookup/', {
          pidx: input.providerRef,
        });
      } catch (error) {
        return {
          state: 'pending',
          providerRef: input.providerRef,
          raw: { error: (error as Error).message },
        };
      }

      const status = (raw.status ?? '').toLowerCase();
      if (status === 'completed') {
        const paidAmount = Number(raw.total_amount) / 100;
        if (!Number.isFinite(paidAmount) || Math.abs(paidAmount - input.amountNpr) > 0.01) {
          return {
            state: 'failed',
            providerRef: input.providerRef,
            raw: { message: 'Paid amount does not match the booking total.', raw },
          };
        }
        return {
          state: 'paid',
          providerRef: raw.transaction_id ?? input.providerRef,
          raw,
        };
      }

      if (['expired', 'user canceled', 'canceled'].includes(status)) {
        return { state: 'failed', providerRef: input.providerRef, raw };
      }

      return { state: 'pending', providerRef: input.providerRef, raw };
    },
    // Khalti webhooks are trusted only after an authenticated lookup call, which
    // confirm() performs, so a payload signature is not required here.
    verifyWebhook(): boolean {
      return true;
    },
  };
}
