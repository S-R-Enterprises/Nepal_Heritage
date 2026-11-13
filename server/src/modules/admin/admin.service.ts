import {
  Prisma,
  type BookingStatus,
  type GemStatus,
  type UserRole,
} from '@prisma/client';
import { conflict, notFound, serviceUnavailable } from '../../common/errors/AppError';
import type { AuthenticatedUser } from '../../common/types/auth';
import type { Pagination } from '../../common/utils/pagination';
import { paginated } from '../../common/utils/pagination';
import { writeAudit } from '../../common/utils/audit';
import { prisma } from '../../db/prisma';
import { isMockPayments } from '../payments/gateways';
import { awardXp, type AwardOutcome } from '../progress/xp.service';
import { awardsGemXp, blocksLastAdmin, canRefundBooking } from './admin.rules';
import type {
  AdminBookingQueryInput,
  AdminEventQueryInput,
  AdminHotelQueryInput,
  AdminUserQueryInput,
  AssignRoleInput,
  ReviewGemInput,
  UpdateEventInput,
} from './admin.schemas';

function startOfUtcDay(now = new Date()): Date {
  return new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
}

function bigintOrNull(value: string): bigint | null {
  if (!/^\d+$/.test(value)) return null;
  try {
    return BigInt(value);
  } catch {
    return null;
  }
}

const adminGemInclude = {
  photos: { select: { id: true, url: true } },
  submitter: { select: { id: true, name: true, nickname: true, email: true } },
} satisfies Prisma.GemInclude;

type AdminGemRow = Prisma.GemGetPayload<{ include: typeof adminGemInclude }>;

export function mapAdminGem(gem: AdminGemRow) {
  return {
    id: gem.id,
    name: gem.name,
    description: gem.description,
    category: gem.category,
    latitude: Number(gem.latitude),
    longitude: Number(gem.longitude),
    status: gem.status,
    reviewNote: gem.reviewNote,
    reviewedAt: gem.reviewedAt,
    createdAt: gem.createdAt,
    photos: gem.photos,
    submittedBy: gem.submitter.nickname ?? gem.submitter.name,
    submitterEmail: gem.submitter.email,
  };
}

export async function adminSummary() {
  const today = startOfUtcDay();
  const [pendingGems, bookingsToday, revenue, operators, refunds] = await Promise.all([
    prisma.gem.count({ where: { status: 'pending' } }),
    prisma.booking.count({ where: { createdAt: { gte: today } } }),
    prisma.booking.aggregate({
      where: { status: 'paid', createdAt: { gte: today } },
      _sum: { totalNpr: true },
    }),
    prisma.user.count({ where: { role: 'operator', deletedAt: null } }),
    prisma.booking.count({ where: { status: 'refunded' } }),
  ]);

  return {
    pendingGems,
    bookingsToday,
    revenueTodayNpr: Number(revenue._sum.totalNpr ?? 0),
    operators,
    refunds,
  };
}

export async function listGemQueue(
  query: { status: string; q?: string },
  pagination: Pagination,
) {
  const where: Prisma.GemWhereInput = {
    status: query.status as GemStatus,
    ...(query.q
      ? {
          OR: [
            { name: { contains: query.q } },
            { description: { contains: query.q } },
          ],
        }
      : {}),
  };

  const [rows, total] = await Promise.all([
    prisma.gem.findMany({
      where,
      include: adminGemInclude,
      orderBy: { createdAt: 'asc' },
      skip: pagination.skip,
      take: pagination.take,
    }),
    prisma.gem.count({ where }),
  ]);

  return paginated(rows.map(mapAdminGem), pagination, total);
}

export async function reviewGem(
  admin: AuthenticatedUser,
  gemId: bigint,
  input: ReviewGemInput,
): Promise<{ gem: ReturnType<typeof mapAdminGem>; xp: AwardOutcome | null }> {
  const existing = await prisma.gem.findUnique({ where: { id: gemId } });
  if (!existing) throw notFound('GEM_NOT_FOUND', 'That hidden gem was not found.');

  return prisma.$transaction(async (tx) => {
    const gem = await tx.gem.update({
      where: { id: gemId },
      data: {
        status: input.decision,
        reviewNote: input.reviewNote ?? null,
        reviewedBy: admin.id,
        reviewedAt: new Date(),
      },
      include: adminGemInclude,
    });

    const xp = awardsGemXp(existing.status, input.decision)
      ? await awardXp(tx, {
          userId: existing.submittedBy,
          type: 'gem_approved',
          sourceId: existing.id,
        })
      : null;

    await writeAudit(tx, {
      actorId: admin.id,
      action: 'admin.gem.review',
      targetType: 'gem',
      targetId: gem.id,
      details: {
        decision: input.decision,
        previousStatus: existing.status,
        reviewNote: input.reviewNote ?? null,
        xpAwarded: xp?.points ?? 0,
      },
    });

    return { gem: mapAdminGem(gem), xp };
  });
}

const adminBookingInclude = {
  user: { select: { id: true, name: true, email: true, nickname: true } },
  items: {
    select: {
      id: true,
      quantity: true,
      ticketType: { select: { name: true, site: { select: { id: true, name: true } } } },
      tickets: { select: { id: true, status: true } },
    },
  },
  payments: {
    select: {
      id: true,
      gateway: true,
      status: true,
      amountNpr: true,
      createdAt: true,
    },
    orderBy: { createdAt: 'desc' },
  },
} satisfies Prisma.BookingInclude;

type AdminBookingRow = Prisma.BookingGetPayload<{ include: typeof adminBookingInclude }>;

export function mapAdminBooking(booking: AdminBookingRow) {
  const tickets = booking.items.flatMap((item) => item.tickets);
  return {
    id: booking.id,
    status: booking.status,
    visitDate: booking.visitDate,
    totalNpr: Number(booking.totalNpr),
    createdAt: booking.createdAt,
    holdExpiresAt: booking.holdExpiresAt,
    idempotencyKey: booking.idempotencyKey,
    user: {
      id: booking.user.id,
      name: booking.user.name,
      email: booking.user.email,
      nickname: booking.user.nickname,
    },
    sites: booking.items.map((item) => item.ticketType.site.name),
    ticketCount: tickets.length,
    usedTickets: tickets.filter((ticket) => ticket.status === 'used').length,
    payments: booking.payments.map((payment) => ({
      id: payment.id,
      gateway: payment.gateway,
      status: payment.status,
      amountNpr: Number(payment.amountNpr),
      createdAt: payment.createdAt,
    })),
  };
}

export async function listAdminBookings(
  query: AdminBookingQueryInput,
  pagination: Pagination,
) {
  const id = query.q ? bigintOrNull(query.q) : null;
  const where: Prisma.BookingWhereInput = {
    ...(query.status ? { status: query.status as BookingStatus } : {}),
    ...(query.q
      ? {
          OR: [
            ...(id ? [{ id }] : []),
            { idempotencyKey: { contains: query.q } },
            { user: { is: { email: { contains: query.q } } } },
            { user: { is: { name: { contains: query.q } } } },
            { user: { is: { nickname: { contains: query.q } } } },
          ],
        }
      : {}),
  };

  const [rows, total] = await Promise.all([
    prisma.booking.findMany({
      where,
      include: adminBookingInclude,
      orderBy: { createdAt: 'desc' },
      skip: pagination.skip,
      take: pagination.take,
    }),
    prisma.booking.count({ where }),
  ]);

  return paginated(rows.map(mapAdminBooking), pagination, total);
}

export async function refundBooking(
  admin: AuthenticatedUser,
  bookingId: bigint,
  reason: string,
) {
  if (!isMockPayments()) {
    const successful = await prisma.payment.count({
      where: { bookingId, status: 'success' },
    });
    if (successful > 0) {
      throw serviceUnavailable(
        'REFUND_GATEWAY_NOT_ENABLED',
        'Live gateway refunds are not enabled on this server yet.',
      );
    }
  }

  return prisma.$transaction(async (tx) => {
    const booking = await tx.booking.findUnique({
      where: { id: bookingId },
      include: adminBookingInclude,
    });
    if (!booking) throw notFound('BOOKING_NOT_FOUND', 'That booking was not found.');

    if (booking.status === 'refunded') return mapAdminBooking(booking);
    if (!canRefundBooking(booking.status)) {
      throw conflict(
        'BOOKING_NOT_REFUNDABLE',
        'Only a paid booking can be refunded.',
      );
    }

    await tx.booking.update({
      where: { id: booking.id },
      data: { status: 'refunded' },
    });
    await tx.payment.updateMany({
      where: { bookingId: booking.id, status: 'success' },
      data: { status: 'refunded' },
    });
    await tx.ticket.updateMany({
      where: { bookingItem: { bookingId: booking.id }, status: 'valid' },
      data: { status: 'cancelled' },
    });

    await writeAudit(tx, {
      actorId: admin.id,
      action: 'admin.booking.refund',
      targetType: 'booking',
      targetId: booking.id,
      details: {
        reason,
        amountNpr: Number(booking.totalNpr),
        mode: isMockPayments() ? 'mock' : 'manual',
      },
    });

    const updated = await tx.booking.findUniqueOrThrow({
      where: { id: booking.id },
      include: adminBookingInclude,
    });
    return mapAdminBooking(updated);
  });
}

const adminUserSelect = {
  id: true,
  name: true,
  email: true,
  nickname: true,
  countryCode: true,
  role: true,
  totalXp: true,
  levelNo: true,
  createdAt: true,
  deletedAt: true,
} satisfies Prisma.UserSelect;

export function mapAdminUser(user: {
  id: bigint;
  name: string;
  email: string;
  nickname: string | null;
  countryCode: string;
  role: UserRole;
  totalXp: number;
  levelNo: number;
  createdAt: Date;
  deletedAt: Date | null;
}) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    nickname: user.nickname,
    countryCode: user.countryCode,
    role: user.role,
    totalXp: user.totalXp,
    levelNo: user.levelNo,
    createdAt: user.createdAt,
    deleted: Boolean(user.deletedAt),
  };
}

export async function listAdminUsers(
  query: AdminUserQueryInput,
  pagination: Pagination,
) {
  const where: Prisma.UserWhereInput = {
    ...(query.role ? { role: query.role as UserRole } : {}),
    ...(query.q
      ? {
          OR: [
            { name: { contains: query.q } },
            { email: { contains: query.q } },
            { nickname: { contains: query.q } },
          ],
        }
      : {}),
  };

  const [rows, total] = await Promise.all([
    prisma.user.findMany({
      where,
      select: adminUserSelect,
      orderBy: { createdAt: 'desc' },
      skip: pagination.skip,
      take: pagination.take,
    }),
    prisma.user.count({ where }),
  ]);

  return paginated(rows.map(mapAdminUser), pagination, total);
}

export async function assignRole(
  admin: AuthenticatedUser,
  userId: bigint,
  input: AssignRoleInput,
) {
  if (admin.id === userId) {
    throw conflict('CANNOT_CHANGE_OWN_ROLE', 'You cannot change your own role.');
  }

  const target = await prisma.user.findUnique({
    where: { id: userId },
    select: { ...adminUserSelect },
  });
  if (!target) throw notFound('USER_NOT_FOUND', 'That user was not found.');

  if (target.role === input.role) return mapAdminUser(target);

  if (target.role === 'admin' && input.role !== 'admin') {
    const adminCount = await prisma.user.count({
      where: { role: 'admin', deletedAt: null },
    });
    if (blocksLastAdmin(target.role, input.role, adminCount)) {
      throw conflict('LAST_ADMIN', 'At least one admin must remain.');
    }
  }

  const updated = await prisma.$transaction(async (tx) => {
    const user = await tx.user.update({
      where: { id: userId },
      data: { role: input.role },
      select: adminUserSelect,
    });
    await writeAudit(tx, {
      actorId: admin.id,
      action: 'admin.user.role',
      targetType: 'user',
      targetId: user.id,
      details: { from: target.role, to: input.role },
    });
    return user;
  });

  return mapAdminUser(updated);
}

const adminHotelInclude = {
  site: { select: { id: true, name: true } },
} satisfies Prisma.HotelInclude;

type AdminHotelRow = Prisma.HotelGetPayload<{ include: typeof adminHotelInclude }>;

export function mapAdminHotel(hotel: AdminHotelRow) {
  return {
    id: hotel.id,
    name: hotel.name,
    hotelType: hotel.hotelType,
    starGrade: hotel.starGrade,
    locallyOwned: hotel.locallyOwned,
    sponsored: hotel.sponsored,
    licenseVerified: hotel.licenseVerified,
    contact: hotel.contact,
    url: hotel.url,
    siteId: hotel.site.id,
    siteName: hotel.site.name,
  };
}

export async function listAdminHotels(
  query: AdminHotelQueryInput,
  pagination: Pagination,
) {
  const where: Prisma.HotelWhereInput = {
    ...(query.verified === undefined ? {} : { licenseVerified: query.verified }),
    ...(query.q
      ? {
          OR: [
            { name: { contains: query.q } },
            { site: { is: { name: { contains: query.q } } } },
          ],
        }
      : {}),
  };

  const [rows, total] = await Promise.all([
    prisma.hotel.findMany({
      where,
      include: adminHotelInclude,
      orderBy: [{ licenseVerified: 'asc' }, { name: 'asc' }],
      skip: pagination.skip,
      take: pagination.take,
    }),
    prisma.hotel.count({ where }),
  ]);

  return paginated(rows.map(mapAdminHotel), pagination, total);
}

export async function verifyHotel(
  admin: AuthenticatedUser,
  hotelId: bigint,
  verified: boolean,
) {
  const existing = await prisma.hotel.findUnique({ where: { id: hotelId } });
  if (!existing) throw notFound('HOTEL_NOT_FOUND', 'That hotel was not found.');

  const updated = await prisma.$transaction(async (tx) => {
    const hotel = await tx.hotel.update({
      where: { id: hotelId },
      data: { licenseVerified: verified },
      include: adminHotelInclude,
    });
    await writeAudit(tx, {
      actorId: admin.id,
      action: 'admin.hotel.verify',
      targetType: 'hotel',
      targetId: hotel.id,
      details: { verified, previous: existing.licenseVerified },
    });
    return hotel;
  });

  return mapAdminHotel(updated);
}

export function mapAdminEvent(event: {
  id: bigint;
  name: string;
  nameNe: string | null;
  description: string;
  startDate: Date;
  endDate: Date;
  nepaliDateText: string;
  city: string;
  verifiedBy: string | null;
  verifiedAt: Date | null;
  active: boolean;
}) {
  return {
    id: event.id,
    name: event.name,
    nameNe: event.nameNe,
    description: event.description,
    startDate: event.startDate,
    endDate: event.endDate,
    nepaliDateText: event.nepaliDateText,
    city: event.city,
    verifiedBy: event.verifiedBy,
    verifiedAt: event.verifiedAt,
    active: event.active,
  };
}

export async function listAdminEvents(
  query: AdminEventQueryInput,
  pagination: Pagination,
) {
  const where: Prisma.EventWhereInput = query.q
    ? {
        OR: [
          { name: { contains: query.q } },
          { nameNe: { contains: query.q } },
          { city: { contains: query.q } },
        ],
      }
    : {};

  const [rows, total] = await Promise.all([
    prisma.event.findMany({
      where,
      orderBy: { startDate: 'desc' },
      skip: pagination.skip,
      take: pagination.take,
    }),
    prisma.event.count({ where }),
  ]);

  return paginated(rows.map(mapAdminEvent), pagination, total);
}

export async function updateAdminEvent(
  admin: AuthenticatedUser,
  eventId: bigint,
  input: UpdateEventInput,
) {
  const existing = await prisma.event.findUnique({
    where: { id: eventId },
  });
  if (!existing) throw notFound('EVENT_NOT_FOUND', 'That festival was not found.');

  const data: Prisma.EventUpdateInput = { ...input };
  if (input.verifiedBy !== undefined) {
    data.verifiedAt = input.verifiedBy ? new Date() : null;
  }

  const updated = await prisma.$transaction(async (tx) => {
    const event = await tx.event.update({ where: { id: eventId }, data });
    await writeAudit(tx, {
      actorId: admin.id,
      action: 'admin.event.update',
      targetType: 'event',
      targetId: event.id,
      details: { fields: Object.keys(input) },
    });
    return event;
  });

  return mapAdminEvent(updated);
}

export async function listAuditLogs(
  query: { action?: string; targetType?: string },
  pagination: Pagination,
) {
  const where: Prisma.AuditLogWhereInput = {
    ...(query.action ? { action: { contains: query.action } } : {}),
    ...(query.targetType ? { targetType: query.targetType } : {}),
  };

  const [rows, total] = await Promise.all([
    prisma.auditLog.findMany({
      where,
      include: { actor: { select: { id: true, name: true, email: true } } },
      orderBy: { createdAt: 'desc' },
      skip: pagination.skip,
      take: pagination.take,
    }),
    prisma.auditLog.count({ where }),
  ]);

  return paginated(
    rows.map((row) => ({
      id: row.id,
      action: row.action,
      targetType: row.targetType,
      targetId: row.targetId,
      details: row.details,
      createdAt: row.createdAt,
      actor: row.actor
        ? { id: row.actor.id, name: row.actor.name, email: row.actor.email }
        : null,
    })),
    pagination,
    total,
  );
}
