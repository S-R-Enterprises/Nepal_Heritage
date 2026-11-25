import { Router } from 'express';
import { readIdempotencyKey } from '../../common/middleware/idempotency';
import { publicRateLimit } from '../../common/middleware/rateLimit';
import { validate } from '../../common/middleware/validate';
import {
  cancel,
  checkout,
  config,
  confirm,
  gatewayReturn,
  initiate,
  webhook,
} from './payments.controller';
import {
  checkoutParams,
  gatewayParams,
  paymentCancelSchema,
  paymentConfirmSchema,
  paymentInitiateSchema,
} from './payments.schemas';

/** Public: gateway webhooks and hosted checkout pages. */
export const paymentsPublicRoutes = Router();

paymentsPublicRoutes.get('/payments/config', config);

paymentsPublicRoutes.post(
  '/payments/:gateway/webhook',
  publicRateLimit,
  validate(gatewayParams, 'params'),
  webhook,
);
paymentsPublicRoutes.get(
  '/payments/:gateway/checkout/:paymentId',
  publicRateLimit,
  validate(checkoutParams, 'params'),
  checkout,
);
paymentsPublicRoutes.get(
  '/payments/:gateway/return',
  publicRateLimit,
  validate(gatewayParams, 'params'),
  gatewayReturn,
);

/** Signed in: initiate and verify a payment for your own booking. */
export const paymentsRoutes = Router();

paymentsRoutes.post(
  '/payments/:gateway/initiate',
  readIdempotencyKey,
  validate(gatewayParams, 'params'),
  validate(paymentInitiateSchema),
  initiate,
);
paymentsRoutes.post(
  '/payments/:gateway/confirm',
  validate(gatewayParams, 'params'),
  validate(paymentConfirmSchema),
  confirm,
);
// Cancellation is an Intent-only operation, so the path is intentionally literal.
paymentsRoutes.post('/payments/esewa/cancel', validate(paymentCancelSchema), cancel);
