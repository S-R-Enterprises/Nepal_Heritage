import type { Prisma } from '@prisma/client';
import { forbidden, notFound, unauthorized } from '../../common/errors/AppError';
import type { AuthenticatedUser } from '../../common/types/auth';
import { localized, type AppLanguage } from '../../common/utils/i18n';
import { signQrToken, verifyQrToken } from '../../common/utils/qr';
import { prisma } from '../../db/prisma';
import { awardXp, type AwardOutcome } from '../progress/xp.service';

export async function getTicket(userId: bigint, ticketId: bigint, lang: AppLanguage = 'en') {
  const ticket = await prisma.ticket.findFirst({
    where: { id: ticketId, bookingItem: { booking: { userId } } },
    include: {
      bookingItem: {
        include: {
          booking: true,
          ticketType: {
            include: {
              site: {
                include: { photos: { orderBy: { sortOrder: 'asc' }, take: 1 } },
              },
            },
          },
        },
      },
    },
  });

  if (!ticket) throw notFound('TICKET_NOT_FOUND', 'That ticket was not found.');

  const site = ticket.bookingItem.ticketType.site;
  const booking = ticket.bookingItem.booking;

  return {
    id: ticket.id,
    qrToken: ticket.qrToken,
    qrPayload: signQrToken(ticket.qrToken),
    status: ticket.status,
    validForDate: ticket.validForDate,
    usedAt: ticket.usedAt,
    ticketTypeName: ticket.bookingItem.ticketType.name,
    bookingId: booking.id,
    bookingStatus: booking.status,
    visitDate: booking.visitDate,
    site: {
      id: site.id,
      name: localized(lang, site.name, site.nameNe),
      nameNe: site.nameNe,
      address: site.address,
      photoUrl: site.photos[0]?.url ?? null,
      latitude: Number(site.latitude),
      longitude: Number(site.longitude),
    },
  };
}

export type ScanResult =
  | 'valid'
  | 'invalid'
  | 'already_used'
  | 'wrong_site'
  | 'expired'
  | 'not_yet_valid'
  | 'cancelled'
  | 'not_paid';

export interface ScanTicketView {
  id: bigint;
  status: string;
  validForDate: Date;
  usedAt: Date | null;
  visitorName: string;
  site: { id: bigint; name: string; nameNe: string | null };
  ticketTypeName: string;
  bookingId: bigint;
}

export interface ScanOutcome {
  result: ScanResult;
  message: string;
  ticket: ScanTicketView | null;
  xp: AwardOutcome | null;
}

const scanInclude = {
  bookingItem: {
    include: {
      ticketType: { include: { site: { select: { id: true, name: true, nameNe: true } } } },
      booking: { include: { user: { select: { name: true, nickname: true } } } },
    },
  },
} satisfies Prisma.TicketInclude;

type TicketRow = Prisma.TicketGetPayload<{ include: typeof scanInclude }>;

function viewOf(ticket: TicketRow): ScanTicketView {
  const item = ticket.bookingItem;
  return {
    id: ticket.id,
    status: ticket.status,
    validForDate: ticket.validForDate,
    usedAt: ticket.usedAt,
    visitorName: item.booking.user.nickname ?? item.booking.user.name,
    site: item.ticketType.site,
    ticketTypeName: item.ticketType.name,
    bookingId: item.bookingId,
  };
}

function no(result: ScanResult, message: string, ticket?: TicketRow): ScanOutcome {
  return { result, message, ticket: ticket ? viewOf(ticket) : null, xp: null };
}

function startOfUtcDay(now = new Date()): Date {
  return new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
}

/**
 * Checks a QR token for an operator's own site and, on success, marks the
 * ticket used, records the visit and awards XP in one transaction.
 */
export async function scanTicket(
  operator: AuthenticatedUser,
  qrToken: string,
): Promise<ScanOutcome> {
  if (!operator) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  if (operator.role !== 'operator' && operator.role !== 'admin') {
    throw forbidden('FORBIDDEN', 'Only operators can scan tickets.');
  }

  const token = verifyQrToken(qrToken);
  if (!token) {
    return no('invalid', 'This is not a Nepal Heritage ticket.');
  }

  const ticket = await prisma.ticket.findUnique({
    where: { qrToken: token },
    include: scanInclude,
  });
  if (!ticket) {
    return no('invalid', 'This is not a Nepal Heritage ticket.');
  }

  const site = ticket.bookingItem.ticketType.site;

  if (operator.role !== 'admin') {
    const owns = await prisma.operatorSite.findUnique({
      where: { userId_siteId: { userId: operator.id, siteId: site.id } },
      select: { userId: true },
    });
    if (!owns) {
      return no('wrong_site', `This ticket is for ${site.name}, not a site you manage.`, ticket);
    }
  }

  const booking = ticket.bookingItem.booking;
  if (booking.status === 'refunded') {
    return no('cancelled', 'This booking was refunded.', ticket);
  }
  if (booking.status === 'cancelled' || booking.status === 'expired') {
    return no('cancelled', 'This booking is no longer valid.', ticket);
  }
  if (booking.status !== 'paid') {
    return no('not_paid', 'This ticket has not been paid for.', ticket);
  }

  if (ticket.status === 'cancelled') {
    return no('cancelled', 'This ticket was cancelled.', ticket);
  }
  if (ticket.status === 'used') {
    return no('already_used', 'This ticket has already been scanned.', ticket);
  }

  const today = startOfUtcDay();
  if (ticket.validForDate.getTime() < today.getTime() || ticket.status === 'expired') {
    await prisma.ticket.updateMany({
      where: { id: ticket.id, status: 'valid' },
      data: { status: 'expired' },
    });
    return no('expired', 'This ticket is past its visit date.', ticket);
  }
  if (ticket.validForDate.getTime() > today.getTime()) {
    return no('not_yet_valid', 'This ticket is for a future visit date.', ticket);
  }

  const scannedAt = new Date();
  return prisma.$transaction(async (tx) => {
    // The status guard makes two simultaneous scans pay out only once.
    const claimed = await tx.ticket.updateMany({
      where: { id: ticket.id, status: 'valid' },
      data: { status: 'used', usedAt: scannedAt, scannedBy: operator.id },
    });

    if (claimed.count === 0) {
      return no('already_used', 'This ticket has already been scanned.', ticket);
    }

    await tx.visit.create({
      data: { userId: booking.userId, siteId: site.id, ticketId: ticket.id, visitedAt: scannedAt },
    });

    const xp = await awardXp(tx, {
      userId: booking.userId,
      type: 'site_visit',
      sourceId: ticket.id,
    });

    await tx.auditLog.create({
      data: {
        actorId: operator.id,
        action: 'ticket.scan',
        targetType: 'ticket',
        targetId: ticket.id,
        details: { result: 'valid', siteId: site.id.toString(), points: xp.points },
      },
    });

    return {
      result: 'valid' as const,
      message: 'Valid ticket. Welcome in.',
      ticket: viewOf({ ...ticket, status: 'used', usedAt: scannedAt }),
      xp,
    };
  });
}
