import type { Gateway } from '@prisma/client';

export interface InitiatePaymentInput {
  paymentId: bigint;
  bookingId: bigint;
  amountNpr: number;
  providerRef: string;
  idempotencyKey: string;
  description: string;
  customerName?: string;
  customerEmail?: string;
}

export interface InitiatePaymentResult {
  checkoutUrl: string | null;
  providerRef: string;
  mock: boolean;
}

export type GatewayPaymentState = 'paid' | 'pending' | 'failed';

export interface ConfirmPaymentInput {
  paymentId: bigint;
  bookingId: bigint;
  amountNpr: number;
  providerRef: string | null;
}

export interface ConfirmPaymentResult {
  state: GatewayPaymentState;
  providerRef: string;
  raw: unknown;
}

export interface GatewayAdapter {
  gateway: Gateway;
  initiate(input: InitiatePaymentInput): Promise<InitiatePaymentResult>;
  confirm(input: ConfirmPaymentInput): Promise<ConfirmPaymentResult>;
  /** True only when a gateway webhook payload carries a valid signature. */
  verifyWebhook?(payload: Record<string, unknown>): boolean;
}
