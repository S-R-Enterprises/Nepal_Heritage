import type { Request, Response } from 'express';
import type { z } from 'zod';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { unauthorized } from '../../common/errors/AppError';
import { esewaSettings, paymentConfig } from './payments.config';
import {
  cancelIntentPayment,
  confirmPayment,
  esewaCheckoutPage,
  gatewayReturnPage,
  handlePaymentWebhook,
  initiatePayment,
} from './payments.service';
import type {
  gatewayParams,
  paymentCancelSchema,
  paymentConfirmSchema,
  paymentInitiateSchema,
} from './payments.schemas';

function requireUser(req: Request) {
  if (!req.user) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  return req.user;
}

function gatewayOf(req: Request): 'esewa' | 'khalti' {
  return (req.params as z.infer<typeof gatewayParams>).gateway;
}

/** Public developer-mode flags for the app (no credentials are returned). */
export const config = asyncHandler(async (_req: Request, res: Response) => {
  const data = paymentConfig();
  res.json({ data, ...data });
});

export const initiate = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  const body = req.body as z.infer<typeof paymentInitiateSchema>;
  const result = await initiatePayment(
    user,
    gatewayOf(req),
    body.bookingId,
    req.idempotencyKey,
    body.flow,
  );
  res.json({
    data: {
      payment: result.payment,
      checkoutUrl: result.checkoutUrl,
      mock: result.mock,
      reused: result.reused,
    },
  });
});

export const confirm = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  const body = req.body as z.infer<typeof paymentConfirmSchema>;
  res.json({
    data: await confirmPayment(user, gatewayOf(req), body.paymentId),
  });
});

export const cancel = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  const body = req.body as z.infer<typeof paymentCancelSchema>;
  res.json({ data: await cancelIntentPayment(user, 'esewa', body.paymentId) });
});

export const webhook = asyncHandler(async (req: Request, res: Response) => {
  const outcome = await handlePaymentWebhook(
    gatewayOf(req),
    (req.body ?? {}) as Record<string, unknown>,
    req.rawBody,
  );
  // Always acknowledge so the gateway does not retry an event we have logged.
  res.status(200).json(outcome);
});

export const checkout = asyncHandler(async (req: Request, res: Response) => {
  const gateway = gatewayOf(req);
  const paymentId = (req.params as unknown as { paymentId: bigint }).paymentId;
  const token = typeof req.query.token === 'string' ? req.query.token : undefined;

  if (gateway !== 'esewa') {
    res.status(404).json({
      error: { code: 'NOT_FOUND', message: 'No hosted checkout page for that gateway.' },
    });
    return;
  }

  const html = await esewaCheckoutPage(paymentId, token);
  const formOrigin = new URL(esewaSettings().formUrl).origin;
  res
    .status(200)
    .type('html')
    .set(
      'Content-Security-Policy',
      `default-src 'none'; style-src 'unsafe-inline'; form-action 'self' ${formOrigin}`,
    )
    .send(html);
});

export const gatewayReturn = asyncHandler(async (req: Request, res: Response) => {
  const status = typeof req.query.status === 'string' ? req.query.status : undefined;
  res
    .status(200)
    .type('html')
    .set('Content-Security-Policy', "default-src 'none'; style-src 'unsafe-inline'")
    .send(gatewayReturnPage(gatewayOf(req), status));
});
