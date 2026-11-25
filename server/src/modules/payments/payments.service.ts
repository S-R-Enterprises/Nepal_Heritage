import { createHash, randomBytes } from 'node:crypto';
import { Prisma, type Gateway, type Payment } from '@prisma/client';
import { env } from '../../config/env';
import { conflict, forbidden, notFound, serviceUnavailable } from '../../common/errors/AppError';
import type { AuthenticatedUser } from '../../common/types/auth';
import { newQrToken } from '../../common/utils/qr';
import { prisma } from '../../db/prisma';
import { esewaSettings, paymentConfig, type PaymentFlow } from './payments.config';
import { gatewayAdapter, isMockPayments } from './gateways';
import type { GatewayPaymentState } from './gateways/gateway.interface';
import { signEsewaPayload, verifyCheckoutToken } from './gateways/esewa.adapter';
import { getBooking } from '../bookings/bookings.service';

export interface PaymentView {
  id: bigint;
  bookingId: bigint;
  gateway: Gateway;
  status: Payment['status'];
  flow: PaymentFlow;
  amountNpr: number;
  gatewayTxnId: string | null;
  createdAt: Date;
}

function mapPayment(payment: Payment): PaymentView {
  return {
    id: payment.id,
    bookingId: payment.bookingId,
    gateway: payment.gateway,
    status: payment.status,
    flow: payment.flow === 'intent' ? 'intent' : 'epay',
    amountNpr: Number(payment.amountNpr),
    gatewayTxnId: payment.gatewayTxnId,
    createdAt: payment.createdAt,
  };
}

function payloadHash(payload: unknown, rawBody?: Buffer): string {
  const value = rawBody ?? Buffer.from(JSON.stringify(payload ?? {}));
  return createHash('sha256').update(value).digest('hex');
}

async function logPaymentEvent(
  paymentId: bigint,
  eventType: string,
  payload: unknown,
  signatureValid: boolean,
  rawBody?: Buffer,
) {
  await prisma.paymentEvent.create({
    data: {
      paymentId,
      eventType,
      payloadHash: payloadHash(payload, rawBody),
      rawPayload: (payload ?? {}) as Prisma.InputJsonValue,
      signatureValid,
    },
  });
}

export async function initiatePayment(
  user: AuthenticatedUser,
  gateway: Gateway,
  bookingId: bigint,
  idempotencyKey?: string,
  flow?: PaymentFlow,
) {
  const effectiveFlow = flow ?? paymentConfig().defaultFlow;
  if (idempotencyKey) {
    const existing = await prisma.payment.findUnique({
      where: { idempotencyKey },
      include: { booking: true },
    });
    if (existing) {
      if (existing.booking.userId !== user.id) {
        throw conflict('IDEMPOTENCY_KEY_REUSED', 'That request key is already in use.');
      }
      if (existing.bookingId !== bookingId || existing.gateway !== gateway) {
        throw conflict(
          'IDEMPOTENCY_KEY_REUSED',
          'That request key was used for a different payment.',
        );
      }
      return {
        payment: mapPayment(existing),
        checkoutUrl: null as string | null,
        mock: isMockPayments(),
        reused: true,
      };
    }
  }

  const booking = await prisma.booking.findFirst({
    where: { id: bookingId, userId: user.id },
    include: {
      items: {
        include: { ticketType: { include: { site: { select: { name: true } } } } },
      },
    },
  });
  if (!booking) throw notFound('BOOKING_NOT_FOUND', 'That booking was not found.');

  if (booking.status === 'paid') {
    throw conflict('BOOKING_ALREADY_PAID', 'This booking is already paid.');
  }
  if (booking.status !== 'pending') {
    throw conflict('BOOKING_NOT_PAYABLE', 'This booking can no longer be paid.');
  }
  if (booking.holdExpiresAt.getTime() <= Date.now()) {
    await prisma.booking.update({
      where: { id: booking.id },
      data: { status: 'expired' },
    });
    throw conflict(
      'BOOKING_EXPIRED',
      'The booking hold expired. Choose tickets again to get a fresh price and hold.',
    );
  }

  const key = idempotencyKey ?? `pay_${booking.id.toString()}_${randomBytes(8).toString('hex')}`;
  const amountNpr = Number(booking.totalNpr);

  const payment = await prisma.payment.create({
    data: {
      bookingId: booking.id,
      gateway,
      idempotencyKey: key,
      amountNpr: booking.totalNpr,
      status: 'initiated',
      flow: effectiveFlow,
    },
  });

  const providerRef = `NH-${payment.id.toString()}-${randomBytes(6).toString('hex')}`;
  const siteName = booking.items[0]?.ticketType.site.name ?? 'Nepal Heritage';

  try {
    const result = await gatewayAdapter(gateway).initiate({
      paymentId: payment.id,
      bookingId: booking.id,
      amountNpr,
      providerRef,
      idempotencyKey: key,
      description: `${siteName} tickets`,
      customerName: user.name,
      customerEmail: user.email,
      flow: effectiveFlow,
    });

    const updated = await prisma.payment.update({
      where: { id: payment.id },
      data: {
        gatewayTxnId: result.providerRef || providerRef,
        ...(gateway === 'esewa'
          ? {
              esewaBookingId: result.gatewayBookingId ?? null,
              esewaCorrelationId: result.gatewayCorrelationId ?? null,
            }
          : {}),
      },
    });

    return {
      payment: mapPayment(updated),
      checkoutUrl: result.checkoutUrl,
      mock: result.mock,
      reused: false,
    };
  } catch (error) {
    await prisma.payment.update({
      where: { id: payment.id },
      data: { status: 'failed' },
    });
    throw error;
  }
}

/** Runs in one transaction: payment success, booking paid and QR tickets. */
async function finalizePayment(paymentId: bigint, providerRef: string): Promise<bigint> {
  return prisma.$transaction(async (tx) => {
    await tx.$queryRaw`SELECT id FROM payments WHERE id = ${paymentId} FOR UPDATE`;

    const payment = await tx.payment.findUnique({
      where: { id: paymentId },
      include: {
        booking: {
          include: {
            items: { include: { tickets: true } },
          },
        },
      },
    });
    if (!payment) throw notFound('PAYMENT_NOT_FOUND', 'That payment was not found.');

    if (payment.status === 'success') return payment.bookingId;
    if (payment.booking.status === 'paid') {
      await tx.payment.update({
        where: { id: payment.id },
        data: { status: 'success', gatewayTxnId: providerRef || payment.gatewayTxnId },
      });
      return payment.bookingId;
    }
    if (payment.booking.status !== 'pending') {
      throw conflict('BOOKING_NOT_PAYABLE', 'This booking can no longer be paid.');
    }

    await tx.payment.update({
      where: { id: payment.id },
      data: {
        status: 'success',
        gatewayTxnId: providerRef || payment.gatewayTxnId,
      },
    });
    await tx.booking.update({
      where: { id: payment.bookingId },
      data: { status: 'paid' },
    });

    const tickets = payment.booking.items.flatMap((item) => {
      if (item.tickets.length > 0) return [];
      return Array.from({ length: item.quantity }, () => ({
        bookingItemId: item.id,
        qrToken: newQrToken(),
        status: 'valid' as const,
        validForDate: payment.booking.visitDate,
      }));
    });
    if (tickets.length > 0) {
      await tx.ticket.createMany({ data: tickets });
    }

    return payment.bookingId;
  });
}

export async function confirmPayment(user: AuthenticatedUser, gateway: Gateway, paymentId: bigint) {
  const payment = await prisma.payment.findFirst({
    where: { id: paymentId, gateway, booking: { userId: user.id } },
    include: { booking: true },
  });
  if (!payment) throw notFound('PAYMENT_NOT_FOUND', 'That payment was not found.');

  if (payment.booking.status === 'paid' || payment.status === 'success') {
    return getBooking(user.id, payment.bookingId);
  }
  if (payment.booking.status !== 'pending') {
    throw conflict('BOOKING_NOT_PAYABLE', 'This booking can no longer be paid.');
  }
  if (payment.booking.holdExpiresAt.getTime() <= Date.now()) {
    await prisma.$transaction([
      prisma.booking.update({
        where: { id: payment.bookingId },
        data: { status: 'expired' },
      }),
      prisma.payment.update({
        where: { id: payment.id },
        data: { status: 'failed' },
      }),
    ]);
    throw conflict('BOOKING_EXPIRED', 'The booking hold expired before payment completed.');
  }

  const result = await gatewayAdapter(gateway).confirm({
    paymentId: payment.id,
    bookingId: payment.bookingId,
    amountNpr: Number(payment.amountNpr),
    providerRef: payment.gatewayTxnId,
    flow: payment.flow === 'intent' ? 'intent' : 'epay',
    gatewayBookingId: payment.esewaBookingId,
    gatewayCorrelationId: payment.esewaCorrelationId,
  });

  await logPaymentEvent(payment.id, `confirm:${result.state}`, result.raw, true);

  if (result.state === 'pending') {
    throw conflict(
      'PAYMENT_PENDING',
      'The gateway has not confirmed the payment yet. Check again in a moment.',
    );
  }
  if (result.state === 'failed') {
    await prisma.$transaction([
      prisma.payment.update({
        where: { id: payment.id },
        data: { status: 'failed', gatewayTxnId: result.providerRef || payment.gatewayTxnId },
      }),
      prisma.booking.update({
        where: { id: payment.bookingId },
        data: { status: 'cancelled' },
      }),
    ]);
    if (gateway === 'esewa' && payment.flow === 'intent') {
      // Best effort: release the authorisation if the gateway did not finish.
      await gatewayAdapter(gateway).cancel?.({
        providerRef: payment.gatewayTxnId,
        flow: 'intent',
        gatewayBookingId: payment.esewaBookingId,
        gatewayCorrelationId: payment.esewaCorrelationId,
      });
    }
    throw conflict('PAYMENT_FAILED', 'The payment was not completed. Please try again.');
  }

  await finalizePayment(payment.id, result.providerRef);
  return getBooking(user.id, payment.bookingId);
}

/** Explicitly release an incomplete eSewa Intent booking from the app. */
export async function cancelIntentPayment(
  user: AuthenticatedUser,
  gateway: Gateway,
  paymentId: bigint,
) {
  if (gateway !== 'esewa') {
    throw notFound('PAYMENT_NOT_FOUND', 'Only eSewa Intent payments can be cancelled.');
  }

  const payment = await prisma.payment.findFirst({
    where: { id: paymentId, gateway, booking: { userId: user.id } },
    include: { booking: true },
  });
  if (!payment) throw notFound('PAYMENT_NOT_FOUND', 'That payment was not found.');

  if (payment.status === 'success' || payment.booking.status === 'paid') {
    throw conflict('PAYMENT_ALREADY_PAID', 'A completed payment cannot be cancelled.');
  }
  if (payment.flow !== 'intent') {
    throw conflict('CANCEL_UNSUPPORTED', 'Only eSewa Intent bookings can be cancelled.');
  }
  if (payment.booking.status !== 'pending') {
    throw conflict('BOOKING_NOT_PAYABLE', 'This booking can no longer be changed.');
  }

  await gatewayAdapter(gateway).cancel?.({
    providerRef: payment.gatewayTxnId,
    flow: 'intent',
    gatewayBookingId: payment.esewaBookingId,
    gatewayCorrelationId: payment.esewaCorrelationId,
  });
  await prisma.payment.update({
    where: { id: payment.id },
    data: { status: 'failed' },
  });
  return { ok: true };
}

interface WebhookOutcome {
  received: boolean;
  processed: boolean;
  state?: GatewayPaymentState | 'duplicate';
  reason?: string;
}

function decodeEsewaPayload(body: Record<string, unknown>): Record<string, unknown> {
  if (typeof body.data !== 'string') return body;
  try {
    const decoded = Buffer.from(body.data, 'base64').toString('utf8');
    const parsed = JSON.parse(decoded) as Record<string, unknown>;
    return parsed;
  } catch {
    return body;
  }
}

export async function handlePaymentWebhook(
  gateway: Gateway,
  body: Record<string, unknown>,
  rawBody?: Buffer,
): Promise<WebhookOutcome> {
  const payload = gateway === 'esewa' ? decodeEsewaPayload(body) : body;
  const providerRef =
    gateway === 'esewa'
      ? String(
          payload.transaction_uuid ??
            payload.transaction_code ??
            payload.correlation_id ??
            payload.booking_id ??
            '',
        )
      : String(payload.pidx ?? payload.purchase_order_id ?? '');

  if (!providerRef) {
    return { received: true, processed: false, reason: 'missing_reference' };
  }

  // ePay sends a transaction_uuid; Intent callbacks only send the gateway ids.
  const candidateRefs = [providerRef];
  if (gateway === 'esewa') {
    for (const key of ['correlation_id', 'booking_id']) {
      const value = String(payload[key] ?? '');
      if (value && !candidateRefs.includes(value)) candidateRefs.push(value);
    }
  }

  const payment = await prisma.payment.findFirst({
    where: {
      gateway,
      OR: [
        ...candidateRefs.map((ref) => ({ gatewayTxnId: ref })),
        ...(gateway === 'esewa'
          ? [
              ...candidateRefs.map((ref) => ({ esewaCorrelationId: ref })),
              ...candidateRefs.map((ref) => ({ esewaBookingId: ref })),
            ]
          : []),
      ],
    },
    include: { booking: true },
  });
  if (!payment) {
    return { received: true, processed: false, reason: 'payment_not_found' };
  }

  // Keep our transaction_uuid as the internal reference even when the webhook
  // identified the payment by an Intent correlation id.
  const paymentRef = payment.gatewayTxnId ?? providerRef;

  const adapter = gatewayAdapter(gateway);
  const signatureValid = adapter.verifyWebhook ? adapter.verifyWebhook(payload) : true;
  await logPaymentEvent(payment.id, 'webhook', payload, signatureValid, rawBody);

  if (!signatureValid) {
    return { received: true, processed: false, reason: 'invalid_signature' };
  }
  if (payment.status === 'success') {
    return { received: true, processed: true, state: 'duplicate' };
  }
  if (payment.booking.status !== 'pending') {
    return { received: true, processed: false, reason: 'booking_not_pending' };
  }

  const result = await adapter.confirm({
    paymentId: payment.id,
    bookingId: payment.bookingId,
    amountNpr: Number(payment.amountNpr),
    providerRef: paymentRef,
    flow: payment.flow === 'intent' ? 'intent' : 'epay',
    gatewayBookingId: payment.esewaBookingId,
    gatewayCorrelationId: payment.esewaCorrelationId,
  });

  if (result.state === 'paid') {
    await finalizePayment(payment.id, result.providerRef);
    return { received: true, processed: true, state: 'paid' };
  }

  if (result.state === 'failed') {
    await prisma.$transaction([
      prisma.payment.update({
        where: { id: payment.id },
        data: { status: 'failed' },
      }),
      prisma.booking.update({
        where: { id: payment.bookingId },
        data: { status: 'cancelled' },
      }),
    ]);
    if (gateway === 'esewa' && payment.flow === 'intent') {
      await adapter.cancel?.({
        providerRef: paymentRef,
        flow: 'intent',
        gatewayBookingId: payment.esewaBookingId,
        gatewayCorrelationId: payment.esewaCorrelationId,
      });
    }
  }

  return { received: true, processed: true, state: result.state };
}

const escapeHtml = (value: string) =>
  value.replace(
    /[&<>"']/g,
    (character) =>
      ({
        '&': '&amp;',
        '<': '&lt;',
        '>': '&gt;',
        '"': '&quot;',
        "'": '&#39;',
      })[character] ?? character,
  );

function page(title: string, body: string): string {
  return `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${escapeHtml(title)}</title>
  <style>
    body { font-family: system-ui, sans-serif; background: #f6f0e4; color: #211d15; margin: 0; }
    main { max-width: 26rem; margin: 10vh auto; background: #fffdf7; border: 1px solid #e3d9c6;
      border-radius: 1.25rem; padding: 1.75rem; }
    h1 { font-size: 1.4rem; margin-top: 0; }
    p { line-height: 1.5; color: #5f5748; }
    button { width: 100%; padding: 0.9rem 1rem; border: 0; border-radius: 0.9rem;
      background: #1f4d3a; color: #fffdf7; font-size: 1rem; font-weight: 600; }
    .amount { font-size: 2rem; font-weight: 700; color: #6d2e46; margin: 0.25rem 0 1rem; }
    .note { font-size: 0.8rem; margin-top: 1.25rem; }
  </style>
</head>
<body><main>${body}</main></body>
</html>`;
}

/**
 * Public HTML page that POSTs the signed form to eSewa. Apps open this URL in
 * the browser; keeping the signature on the server avoids shipping the secret.
 */
export async function esewaCheckoutPage(paymentId: bigint, token?: string) {
  if (!verifyCheckoutToken(paymentId, token)) {
    throw forbidden('INVALID_CHECKOUT_TOKEN', 'This checkout link is not valid.');
  }
  if (isMockPayments()) {
    throw conflict(
      'PAYMENTS_IN_MOCK_MODE',
      'Payments are in mock mode. Confirm the payment from the app instead.',
    );
  }
  const settings = esewaSettings();
  if (!settings.merchantId || !settings.secret) {
    throw serviceUnavailable('ESEWA_NOT_CONFIGURED', 'eSewa is not configured yet.');
  }

  const payment = await prisma.payment.findFirst({
    where: { id: paymentId, gateway: 'esewa' },
    include: {
      booking: {
        include: {
          items: { include: { ticketType: { include: { site: true } } } },
        },
      },
    },
  });
  if (!payment) throw notFound('PAYMENT_NOT_FOUND', 'That payment was not found.');
  if (payment.status === 'success' || payment.booking.status === 'paid') {
    return page(
      'Already paid',
      '<h1>Payment complete</h1><p>This booking is already paid. Return to the Nepal Heritage app to see your tickets.</p>',
    );
  }
  if (payment.booking.status !== 'pending') {
    return page(
      'Booking closed',
      '<h1>Booking closed</h1><p>This booking is no longer payable. Return to the app and choose tickets again.</p>',
    );
  }

  const transactionUuid = payment.gatewayTxnId;
  if (!transactionUuid) throw conflict('PAYMENT_NOT_READY', 'The payment is not ready yet.');

  const amount = Number(payment.amountNpr).toFixed(2);
  const signature = signEsewaPayload(amount, transactionUuid, settings.merchantId);
  const siteName = payment.booking.items[0]?.ticketType.site.name ?? 'Nepal Heritage';
  const successUrl = `${env.PUBLIC_API_URL}/payments/esewa/return?status=success`;
  const failureUrl = `${env.PUBLIC_API_URL}/payments/esewa/return?status=failure`;
  const fields: Record<string, string> = {
    amount,
    tax_amount: '0',
    total_amount: amount,
    transaction_uuid: transactionUuid,
    product_code: settings.merchantId,
    product_service_charge: '0',
    product_delivery_charge: '0',
    success_url: successUrl,
    failure_url: failureUrl,
    signed_field_names: 'total_amount,transaction_uuid,product_code',
    signature,
  };
  const inputs = Object.entries(fields)
    .map(
      ([name, value]) =>
        `<input type="hidden" name="${escapeHtml(name)}" value="${escapeHtml(value)}">`,
    )
    .join('\n');

  return page(
    'Pay with eSewa',
    `<h1>Pay with eSewa</h1>
     <p>${escapeHtml(siteName)} · Booking #${payment.bookingId.toString()}</p>
     <p class="amount">Rs ${escapeHtml(amount)}</p>
     <form method="post" action="${escapeHtml(settings.formUrl)}">
       ${inputs}
       <button type="submit">Continue to eSewa</button>
     </form>
     <p class="note">After paying, return to the Nepal Heritage app. The app confirms the payment with eSewa before issuing tickets.</p>`,
  );
}

export function gatewayReturnPage(gateway: Gateway, status?: string): string {
  const success = status === 'success';
  return page(
    success ? 'Payment submitted' : 'Payment not completed',
    `<h1>${success ? 'Payment submitted' : 'Payment not completed'}</h1>
     <p>${
       success
         ? 'Return to the Nepal Heritage app to confirm the payment and open your tickets.'
         : 'You can return to the app and try again. Your held tickets will be released when the hold expires.'
     }</p>
     <p class="note">Gateway: ${escapeHtml(gateway)}</p>`,
  );
}
