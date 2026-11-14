import { Prisma } from '@prisma/client';
import { env } from '../../config/env';
import { ticketCategoryFor } from '../../config/constants';
import { badRequest, conflict, notFound } from '../../common/errors/AppError';
import type { AuthenticatedUser } from '../../common/types/auth';
import type { AppLanguage } from '../../common/utils/i18n';
import { localized } from '../../common/utils/i18n';
import type { Pagination, PaginatedResult } from '../../common/utils/pagination';
import { paginated } from '../../common/utils/pagination';
import { prisma } from '../../db/prisma';
import type { z } from 'zod';
import type { createBookingSchema, bookingListQuery } from './bookings.schemas';

type CreateBookingInput = z.infer<typeof createBookingSchema>;
type BookingListInput = z.infer<typeof bookingListQuery>;

const bookingInclude = {
  items: {
    include: {
      ticketType: {
        include: {
          site: {
            include: {
              photos: { orderBy: { sortOrder: 'asc' }, take: 1 },
            },
          },
        },
      },
      tickets: { orderBy: { id: 'asc' } },
    },
  },
  payments: { orderBy: { createdAt: 'desc' } },
} satisfies Prisma.BookingInclude;

type BookingRow = Prisma.BookingGetPayload<{ include: typeof bookingInclude }>;

const MAX_ADVANCE_DAYS = 90;

export type BookingView = ReturnType<typeof mapBooking>;

export function mapBooking(booking: BookingRow, lang: AppLanguage = 'en') {
  const site = booking.items[0]?.ticketType.site;
  return {
    id: booking.id,
    status: booking.status,
    visitDate: booking.visitDate,
    totalNpr: Number(booking.totalNpr),
    holdExpiresAt: booking.holdExpiresAt,
    createdAt: booking.createdAt,
    site: site
      ? {
          id: site.id,
          name: localized(lang, site.name, site.nameNe),
          nameNe: site.nameNe,
          photoUrl: site.photos[0]?.url ?? null,
          latitude: Number(site.latitude),
          longitude: Number(site.longitude),
        }
      : null,
    items: booking.items.map((item) => ({
      id: item.id,
      ticketTypeId: item.ticketTypeId,
      name: item.ticketType.name,
      category: item.ticketType.category,
      quantity: item.quantity,
      unitPriceNpr: Number(item.unitPriceNpr),
      lineTotalNpr: Number(item.unitPriceNpr) * item.quantity,
      tickets: item.tickets.map((ticket) => ({
        id: ticket.id,
        status: ticket.status,
        validForDate: ticket.validForDate,
        usedAt: ticket.usedAt,
      })),
    })),
    payments: booking.payments.map((payment) => ({
      id: payment.id,
      gateway: payment.gateway,
      status: payment.status,
      amountNpr: Number(payment.amountNpr),
      gatewayTxnId: payment.gatewayTxnId,
      createdAt: payment.createdAt,
    })),
  };
}

function parseVisitDate(value: string): Date {
  const date = new Date(`${value}T00:00:00.000Z`);
  if (Number.isNaN(date.getTime())) {
    throw badRequest('INVALID_VISIT_DATE', 'Use YYYY-MM-DD for the visit date.');
  }

  const today = new Date();
  today.setUTCHours(0, 0, 0, 0);
  if (date < today) {
    throw badRequest('VISIT_DATE_IN_PAST', 'Choose today or a future date.');
  }

  const latest = new Date(today);
  latest.setUTCDate(latest.getUTCDate() + MAX_ADVANCE_DAYS);
  if (date > latest) {
    throw badRequest(
      'VISIT_DATE_TOO_FAR',
      `Bookings open ${MAX_ADVANCE_DAYS} days in advance.`,
    );
  }

  return date;
}

async function capacityUsed(
  tx: Prisma.TransactionClient,
  ticketTypeId: bigint,
  visitDate: Date,
): Promise<number> {
  const rows = await tx.$queryRaw<{ qty: unknown }[]>`
    SELECT COALESCE(SUM(bi.quantity), 0) AS qty
    FROM booking_items bi
    JOIN bookings b ON b.id = bi.booking_id
    WHERE bi.ticket_type_id = ${ticketTypeId}
      AND b.visit_date = ${visitDate}
      AND (
        b.status = 'paid'
        OR (b.status = 'pending' AND b.hold_expires_at > ${new Date()})
      )
  `;
  return Number(rows[0]?.qty ?? 0);
}

export async function createBooking(
  user: AuthenticatedUser,
  input: CreateBookingInput,
  idempotencyKey?: string,
): Promise<{ booking: BookingView; reused: boolean }> {
  if (idempotencyKey) {
    const existing = await prisma.booking.findUnique({
      where: { idempotencyKey },
      include: bookingInclude,
    });
    if (existing) {
      if (existing.userId !== user.id) {
        throw conflict('IDEMPOTENCY_KEY_REUSED', 'That request key is already in use.');
      }
      return { booking: mapBooking(existing), reused: true };
    }
  }

  const visitDate = parseVisitDate(input.visitDate);
  const category = ticketCategoryFor(user.countryCode);
  const ids = input.items.map((item) => item.ticketTypeId);

  const ticketTypes = await prisma.ticketType.findMany({
    where: { id: { in: ids }, active: true },
    include: { site: true },
  });
  const byId = new Map(ticketTypes.map((ticket) => [ticket.id.toString(), ticket]));

  for (const item of input.items) {
    const ticket = byId.get(item.ticketTypeId.toString());
    if (!ticket || !ticket.site.active) {
      throw notFound('TICKET_TYPE_NOT_FOUND', 'That ticket type is not available.');
    }
    if (ticket.category !== category) {
      throw badRequest(
        'WRONG_TICKET_CATEGORY',
        'That ticket price is not available for your country.',
      );
    }
  }

  const siteIds = new Set(
    input.items.map((item) => byId.get(item.ticketTypeId.toString())!.siteId.toString()),
  );
  if (siteIds.size !== 1) {
    throw badRequest(
      'MULTIPLE_SITES',
      'Book tickets for one heritage site at a time.',
    );
  }

  const totalNpr = input.items.reduce((sum, item) => {
    const ticket = byId.get(item.ticketTypeId.toString())!;
    return sum + Number(ticket.priceNpr) * item.quantity;
  }, 0);

  const holdExpiresAt = new Date(Date.now() + env.HOLD_MINUTES * 60_000);
  const ordered = [...input.items].sort((a, b) =>
    a.ticketTypeId < b.ticketTypeId ? -1 : a.ticketTypeId > b.ticketTypeId ? 1 : 0,
  );

  try {
    const booking = await prisma.$transaction(async (tx) => {
      // Lock in a stable order so two buyers cannot oversell the same row.
      for (const item of ordered) {
        await tx.$queryRaw`SELECT id FROM ticket_types WHERE id = ${item.ticketTypeId} FOR UPDATE`;
      }

      for (const item of ordered) {
        const ticket = byId.get(item.ticketTypeId.toString())!;
        if (ticket.dailyCapacity == null) continue;

        const used = await capacityUsed(tx, item.ticketTypeId, visitDate);
        const remaining = ticket.dailyCapacity - used;
        if (item.quantity > remaining) {
          throw conflict('TICKETS_UNAVAILABLE', 'Not enough tickets are left for that date.', {
            ticketTypeId: item.ticketTypeId,
            remaining: Math.max(0, remaining),
          });
        }
      }

      const created = await tx.booking.create({
        data: {
          userId: user.id,
          visitDate,
          totalNpr,
          holdExpiresAt,
          idempotencyKey: idempotencyKey ?? null,
          items: {
            create: input.items.map((item) => ({
              ticketTypeId: item.ticketTypeId,
              quantity: item.quantity,
              unitPriceNpr: byId.get(item.ticketTypeId.toString())!.priceNpr,
            })),
          },
        },
        include: bookingInclude,
      });
      return created;
    });

    return { booking: mapBooking(booking), reused: false };
  } catch (error) {
    // A request retried at the same moment can hit the unique key after the
    // pre-check; return the booking the first request created.
    if (
      idempotencyKey &&
      error instanceof Prisma.PrismaClientKnownRequestError &&
      error.code === 'P2002'
    ) {
      const existing = await prisma.booking.findUnique({
        where: { idempotencyKey },
        include: bookingInclude,
      });
      if (existing && existing.userId === user.id) {
        return { booking: mapBooking(existing), reused: true };
      }
    }
    throw error;
  }
}

export async function listMyBookings(
  userId: bigint,
  _query: BookingListInput,
  pagination: Pagination,
  lang: AppLanguage,
): Promise<PaginatedResult<BookingView>> {
  const [rows, total] = await Promise.all([
    prisma.booking.findMany({
      where: { userId },
      include: bookingInclude,
      orderBy: { createdAt: 'desc' },
      skip: pagination.skip,
      take: pagination.take,
    }),
    prisma.booking.count({ where: { userId } }),
  ]);

  return paginated(rows.map((row) => mapBooking(row, lang)), pagination, total);
}

export async function getBooking(
  userId: bigint,
  bookingId: bigint,
  lang: AppLanguage = 'en',
): Promise<BookingView> {
  const booking = await prisma.booking.findFirst({
    where: { id: bookingId, userId },
    include: bookingInclude,
  });
  if (!booking) throw notFound('BOOKING_NOT_FOUND', 'That booking was not found.');
  return mapBooking(booking, lang);
}

export async function cancelBooking(userId: bigint, bookingId: bigint): Promise<BookingView> {
  const booking = await prisma.booking.findFirst({ where: { id: bookingId, userId } });
  if (!booking) throw notFound('BOOKING_NOT_FOUND', 'That booking was not found.');

  if (booking.status === 'cancelled') {
    return getBooking(userId, bookingId);
  }
  if (booking.status !== 'pending') {
    throw conflict(
      'BOOKING_NOT_CANCELLABLE',
      'Only an unpaid booking can be cancelled. Contact support for a refund.',
    );
  }

  await prisma.$transaction([
    prisma.booking.update({
      where: { id: bookingId },
      data: { status: 'cancelled' },
    }),
    prisma.payment.updateMany({
      where: { bookingId, status: 'initiated' },
      data: { status: 'failed' },
    }),
  ]);

  return getBooking(userId, bookingId);
}

/** Marks pending bookings whose hold has run out. Called by the scheduler. */
export async function expireStaleBookings(): Promise<number> {
  const result = await prisma.booking.updateMany({
    where: { status: 'pending', holdExpiresAt: { lt: new Date() } },
    data: { status: 'expired' },
  });
  return result.count;
}
