import type { Gateway } from '@prisma/client';
import type { PaymentFlow } from '../payments.config';

export interface InitiatePaymentInput {
  paymentId: bigint;
  bookingId: bigint;
  amountNpr: number;
  providerRef: string;
  idempotencyKey: string;
  description: string;
  customerName?: string;
  customerEmail?: string;
  /** eSewa only; other gateways ignore it. */
  flow?: PaymentFlow;
}

export interface InitiatePaymentResult {
  checkoutUrl: string | null;
  providerRef: string;
  mock: boolean;
  /** eSewa Intent book response identifiers, persisted for status/cancel. */
  gatewayBookingId?: string | null;
  gatewayCorrelationId?: string | null;
}

export type GatewayPaymentState = 'paid' | 'pending' | 'failed';

export interface ConfirmPaymentInput {
  paymentId: bigint;
  bookingId: bigint;
  amountNpr: number;
  providerRef: string | null;
  flow?: PaymentFlow;
  /** Required for eSewa Intent status checks. */
  gatewayBookingId?: string | null;
  gatewayCorrelationId?: string | null;
}

export interface ConfirmPaymentResult {
  state: GatewayPaymentState;
  providerRef: string;
  raw: unknown;
}

export interface LookupPaymentInput {
  providerRef: string | null;
  amountNpr: number;
  flow?: PaymentFlow;
  gatewayBookingId?: string | null;
  gatewayCorrelationId?: string | null;
}

export interface LookupPaymentResult {
  state: GatewayPaymentState;
  providerRef: string;
  /** Amount reported by the gateway in NPR, when it reports one. */
  amountNpr: number | null;
  raw: unknown;
}

export interface CancelPaymentInput {
  providerRef: string | null;
  flow?: PaymentFlow;
  /** eSewa Intent cancel requires the booking id returned by the book API. */
  gatewayBookingId?: string | null;
  gatewayCorrelationId?: string | null;
}

export interface RefundPaymentInput {
  providerRef: string | null;
  amountNpr: number;
  reason: string;
}

export interface RefundPaymentResult {
  refunded: boolean;
  raw: unknown;
}

export interface GatewayAdapter {
  gateway: Gateway;
  initiate(input: InitiatePaymentInput): Promise<InitiatePaymentResult>;
  confirm(input: ConfirmPaymentInput): Promise<ConfirmPaymentResult>;
  /** Reads the gateway's own record of a payment, for reconciliation. */
  lookup?(input: LookupPaymentInput): Promise<LookupPaymentResult>;
  /** Refunds a successful payment through the gateway. */
  refund?(input: RefundPaymentInput): Promise<RefundPaymentResult>;
  /** True only when a gateway webhook payload carries a valid signature. */
  verifyWebhook?(payload: Record<string, unknown>): boolean;
  /** Releases an authorised payment that was not completed. */
  cancel?(input: string | null | CancelPaymentInput): Promise<void>;
}
