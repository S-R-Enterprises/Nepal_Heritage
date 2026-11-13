import type { Gateway } from '@prisma/client';
import type {
  ConfirmPaymentInput,
  ConfirmPaymentResult,
  GatewayAdapter,
  InitiatePaymentInput,
  InitiatePaymentResult,
} from './gateway.interface';

/**
 * Development-only adapter. It never touches a gateway and lets the app test
 * the full booking -> payment -> ticket flow locally. The app calls
 * POST /payments/{gateway}/confirm to simulate a successful payment.
 */
export function createMockAdapter(gateway: Gateway): GatewayAdapter {
  return {
    gateway,
    async initiate(input: InitiatePaymentInput): Promise<InitiatePaymentResult> {
      return {
        checkoutUrl: null,
        providerRef: input.providerRef,
        mock: true,
      };
    },
    async confirm(_input: ConfirmPaymentInput): Promise<ConfirmPaymentResult> {
      return {
        state: 'paid',
        providerRef: `MOCK-${Date.now()}`,
        raw: { mock: true, message: 'Payment auto-approved in mock mode.' },
      };
    },
  };
}
