import type { Gateway } from '@prisma/client';
import { env, isProduction } from '../../../config/env';
import { serviceUnavailable } from '../../../common/errors/AppError';
import type { GatewayAdapter } from './gateway.interface';
import { createEsewaAdapter } from './esewa.adapter';
import { createKhaltiAdapter } from './khalti.adapter';
import { createMockAdapter } from './mock.adapter';

export function isMockPayments(): boolean {
  return env.PAYMENTS_MODE === 'mock';
}

export function gatewayAdapter(gateway: Gateway): GatewayAdapter {
  if (isMockPayments()) {
    if (isProduction) {
      throw serviceUnavailable(
        'PAYMENTS_MISCONFIGURED',
        'Mock payments must not be enabled in production.',
      );
    }
    return createMockAdapter(gateway);
  }

  return gateway === 'esewa' ? createEsewaAdapter() : createKhaltiAdapter();
}
