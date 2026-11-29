import { Prisma, type BookingStatus, type GemStatus, type UserRole } from '@prisma/client';
import {
  badRequest,
  conflict,
  notFound,
  serviceUnavailable,
} from '../../common/errors/AppError';
import type { AuthenticatedUser } from '../../common/types/auth';
import type { Pagination } from '../../common/utils/pagination';
import { paginated } from '../../common/utils/pagination';
import { writeAudit } from '../../common/utils/audit';
import { prisma } from '../../db/prisma';
import { reconciliationReport } from '../../jobs/reconcile.job';
import { gatewayAdapter, isMockPayments } from '../payments/gateways';
import { awardXp, type AwardOutcome } from '../progress/xp.service';
import { distanceMeters } from '../gems/gems.service';
import { signedReadUrlFor } from '../uploads/uploads.service';
import { awardsGemXp, blocksLastAdmin, canRefundBooking, unclearedFlags } from './admin.rules';
import type {
  AdminBookingQueryInput,
  AdminEventQueryInput,
  AdminHotelQueryInput,
  AdminSiteQueryInput,
  AdminUserQueryInput,
  AssignRoleInput,
  ReplaceSitePhotosInput,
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
  photos: {
    select: {
      id: true,
      url: true,
      storageKey: true,
      processedKey: true,
      status: true,
    },
  },
  submitter: { select: { id: true, name: true, nickname: true, email: true } },
} satisfies Prisma.GemInclude;

type AdminGemRow = Prisma.GemGetPayload<{ include: typeof adminGemInclude }>;

export async function mapAdminGem(gem: AdminGemRow) {
  const hasOriginal =
    gem.originalLatitude !== null && gem.originalLongitude !== null;
  const pinMovedM = hasOriginal
    ? Math.round(
        distanceMeters(
          Number(gem.originalLatitude),
          Number(gem.originalLongitude),
          Number(gem.latitude),
          Number(gem.longitude),
        ),
      )
    : null;

  // The database url of an incoming photo is a private marker, never a public
  // URL. Editors get a short-lived signed GET instead.
  const photos = await Promise.all(
    gem.photos.map(async (photo) => ({
      ...photo,
      url:
        photo.storageKey && photo.status !== 'ready'
          ? await signedReadUrlFor(photo.storageKey)
          : photo.url,
    })),
  );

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
    photos,
    submittedBy: gem.submitter.nickname ?? gem.submitter.name,
    submitterEmail: gem.submitter.email,
    // Capture evidence for the editor queue.
    localUuid: gem.clientUuid,
    source: gem.source,
    accuracyM: gem.accuracyM,
    capturedAt: gem.capturedAt,
    receivedAt: gem.receivedAt,
    isMocked: gem.isMocked,
    isSacred: gem.isSacred,
    flags: gem.flags,
    originalLatitude: hasOriginal ? Number(gem.originalLatitude) : null,
    originalLongitude: hasOriginal ? Number(gem.originalLongitude) : null,
    pinMovedM,
    publishedAt: gem.publishedAt,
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

export async function listGemQueue(query: { status: string; q?: string }, pagination: Pagination) {
  const where: Prisma.GemWhereInput = {
    status: query.status as GemStatus,
    ...(query.q
      ? {
          OR: [{ name: { contains: query.q } }, { description: { contains: query.q } }],
        }
      : {}),
  };

  const [rows, total] = await Promise.all([
    prisma.gem.findMany({
      where,
      include: adminGemInclude,
      orderBy: { receivedAt: 'asc' },
    }),
    prisma.gem.count({ where }),
  ]);

  // Careful-review items (sacred/private) go first, then oldest first. Sorting
  // here avoids a database-specific array-contains expression in Prisma.
  rows.sort((a, b) => {
    const aSacred = a.flags.includes('sacred_or_private') ? 1 : 0;
    const bSacred = b.flags.includes('sacred_or_private') ? 1 : 0;
    return (
      bSacred - aSacred ||
      a.receivedAt.getTime() - b.receivedAt.getTime() ||
      (a.id < b.id ? -1 : a.id > b.id ? 1 : 0)
    );
  });

  const page = rows.slice(pagination.skip, pagination.skip + pagination.take);
  return paginated(await Promise.all(page.map(mapAdminGem)), pagination, total);
}

export async function reviewGem(
  admin: AuthenticatedUser,
  gemId: bigint,
  input: ReviewGemInput,
): Promise<{
  gem: Awaited<ReturnType<typeof mapAdminGem>>;
  xp: AwardOutcome | null;
  flags: string[];
  xpSuppressed: boolean;
}> {
  const existing = await prisma.gem.findUnique({ where: { id: gemId } });
  if (!existing) throw notFound('GEM_NOT_FOUND', 'That hidden gem was not found.');

  // A camera gem must have a cleaned public copy before it can go live. The
  // editor can still review the incoming photo while processing is running.
  const photos = await prisma.gemPhoto.findMany({
    where: { gemId },
    select: { status: true, storageKey: true },
  });
  const unprocessedCameraPhotos = photos.some(
    (photo) => photo.storageKey !== null && photo.status !== 'ready',
  );
  if (input.decision === 'approved' && unprocessedCameraPhotos) {
    throw conflict(
      'PHOTOS_NOT_READY',
      'Wait for the photos to finish processing before publishing this gem.',
    );
  }

  const clearedFlags = input.clearAllFlags
    ? [...existing.flags]
    : (input.clearFlags ?? []);
  const remainingFlags = unclearedFlags(existing.flags, clearedFlags);

  const editedLatitude = input.latitude ?? Number(existing.latitude);
  const editedLongitude = input.longitude ?? Number(existing.longitude);
  const finalName = input.name ?? existing.name;
  const finalCategory = input.category ?? existing.category;
  if (input.decision === 'approved' && (!finalName || !finalCategory)) {
    throw badRequest(
      'GEM_DETAILS_REQUIRED',
      'Add a place name and category before publishing this gem.',
    );
  }

  // A pin moved more than 500 m from the original phone fix needs a second
  // look, so the server adds the flag instead of trusting the editor UI.
  const pinMovedFar =
    existing.originalLatitude !== null &&
    existing.originalLongitude !== null &&
    distanceMeters(
      Number(existing.originalLatitude),
      Number(existing.originalLongitude),
      editedLatitude,
      editedLongitude,
    ) > 500;
  const finalFlags = [...remainingFlags];
  if (pinMovedFar && !finalFlags.includes('moved_pin_far')) {
    finalFlags.push('moved_pin_far');
  }
  if (input.isSacred === true && !finalFlags.includes('sacred_or_private')) {
    finalFlags.push('sacred_or_private');
  }
  if (input.isSacred === false) {
    const index = finalFlags.indexOf('sacred_or_private');
    if (index >= 0) finalFlags.splice(index, 1);
  }
  const canAward = awardsGemXp(existing.status, input.decision, existing.flags, clearedFlags);

  return prisma.$transaction(async (tx) => {
    const gem = await tx.gem.update({
      where: { id: gemId },
      data: {
        name: finalName,
        description: input.description ?? existing.description,
        category: finalCategory,
        latitude: editedLatitude,
        longitude: editedLongitude,
        isSacred: input.isSacred ?? existing.isSacred,
        source: pinMovedFar ? 'camera_adjusted' : existing.source,
        status: input.decision,
        reviewNote: input.reviewNote ?? null,
        reviewedBy: admin.id,
        reviewedAt: new Date(),
        flags: { set: finalFlags },
        publishedAt:
          input.decision === 'approved' ? (existing.publishedAt ?? new Date()) : null,
      },
      include: adminGemInclude,
    });

    const xp = canAward
      ? await awardXp(tx, {
          userId: existing.submittedBy,
          type: 'gem_approved',
          sourceId: existing.id,
        })
      : null;

    await tx.gemStatusEvent.create({
      data: {
        gemId: gem.id,
        fromStatus: existing.status,
        toStatus: input.decision,
        actorId: admin.id,
        reason: input.reviewNote ?? null,
      },
    });

    await writeAudit(tx, {
      actorId: admin.id,
      action: 'admin.gem.review',
      targetType: 'gem',
      targetId: gem.id,
      details: {
        decision: input.decision,
        previousStatus: existing.status,
        reviewNote: input.reviewNote ?? null,
        clearedFlags,
        remainingFlags: finalFlags,
        pinMovedFar,
        xpAwarded: xp?.points ?? 0,
        xpSuppressed: !canAward && input.decision === 'approved',
      },
    });

    return {
      gem: await mapAdminGem(gem),
      xp,
      flags: finalFlags,
      xpSuppressed: !canAward && input.decision === 'approved',
    };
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

export async function listAdminBookings(query: AdminBookingQueryInput, pagination: Pagination) {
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

async function applyRefund(
  admin: AuthenticatedUser,
  bookingId: bigint,
  paymentId: bigint | null,
  reason: string,
) {
  return prisma.$transaction(async (tx) => {
    const booking = await tx.booking.findUnique({
      where: { id: bookingId },
      include: adminBookingInclude,
    });
    if (!booking) throw notFound('BOOKING_NOT_FOUND', 'That booking was not found.');

    if (booking.status === 'refunded') return mapAdminBooking(booking);
    if (!canRefundBooking(booking.status)) {
      throw conflict('BOOKING_NOT_REFUNDABLE', 'Only a paid booking can be refunded.');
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
      action: 'admin.payment.refund',
      targetType: paymentId ? 'payment' : 'booking',
      targetId: paymentId ?? booking.id,
      details: {
        bookingId: booking.id.toString(),
        paymentId: paymentId?.toString() ?? null,
        reason,
        amountNpr: Number(booking.totalNpr),
        mode: isMockPayments() ? 'mock' : 'gateway',
      },
    });

    const updated = await tx.booking.findUniqueOrThrow({
      where: { id: booking.id },
      include: adminBookingInclude,
    });
    return mapAdminBooking(updated);
  });
}

/** Refunds the payment with this id through its gateway, then cancels tickets. */
export async function refundPayment(admin: AuthenticatedUser, paymentId: bigint, reason: string) {
  const payment = await prisma.payment.findUnique({ where: { id: paymentId } });
  if (!payment) throw notFound('PAYMENT_NOT_FOUND', 'That payment was not found.');

  if (payment.status === 'refunded') {
    const booking = await prisma.booking.findUnique({
      where: { id: payment.bookingId },
      include: adminBookingInclude,
    });
    if (!booking) throw notFound('BOOKING_NOT_FOUND', 'That booking was not found.');
    return mapAdminBooking(booking);
  }

  if (payment.status !== 'success') {
    throw conflict('PAYMENT_NOT_REFUNDABLE', 'Only a successful payment can be refunded.');
  }

  const adapter = gatewayAdapter(payment.gateway);
  if (!adapter.refund) {
    throw serviceUnavailable(
      'REFUND_GATEWAY_NOT_ENABLED',
      'Refunds for this gateway are not enabled on this server yet.',
    );
  }

  await adapter.refund({
    providerRef: payment.gatewayTxnId,
    amountNpr: Number(payment.amountNpr),
    reason,
  });

  return applyRefund(admin, payment.bookingId, payment.id, reason);
}

/** Backwards-compatible helper for callers that only know the booking id. */
export async function refundBooking(admin: AuthenticatedUser, bookingId: bigint, reason: string) {
  const payment = await prisma.payment.findFirst({
    where: { bookingId, status: 'success' },
    orderBy: { createdAt: 'desc' },
    select: { id: true },
  });

  if (!payment) {
    return applyRefund(admin, bookingId, null, reason);
  }

  return refundPayment(admin, payment.id, reason);
}

export async function getReconciliation(date: string) {
  return reconciliationReport(date);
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

export async function listAdminUsers(query: AdminUserQueryInput, pagination: Pagination) {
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

export async function assignRole(admin: AuthenticatedUser, userId: bigint, input: AssignRoleInput) {
  if (admin.id === userId) {
    throw conflict('CANNOT_CHANGE_OWN_ROLE', 'You cannot change your own role.');
  }

  const target = await prisma.user.findUnique({
    where: { id: userId },
    select: { ...adminUserSelect },
  });
  if (!target) throw notFound('USER_NOT_FOUND', 'That user was not found.');

  const siteIds = input.role === 'operator' ? input.siteIds : undefined;
  if (siteIds && siteIds.length > 0) {
    const found = await prisma.site.count({ where: { id: { in: siteIds } } });
    if (found !== siteIds.length) {
      throw notFound('SITE_NOT_FOUND', 'One of those heritage sites was not found.');
    }
  }

  if (target.role === input.role && siteIds === undefined) return mapAdminUser(target);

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

    // An operator manages exactly the sites assigned here. An admin can manage
    // every site, and a traveler manages none.
    if (input.role === 'operator' && siteIds !== undefined) {
      await tx.operatorSite.deleteMany({ where: { userId } });
      if (siteIds.length > 0) {
        await tx.operatorSite.createMany({
          data: siteIds.map((siteId) => ({ userId, siteId })),
        });
      }
    } else if (input.role !== 'operator') {
      await tx.operatorSite.deleteMany({ where: { userId } });
    }

    await writeAudit(tx, {
      actorId: admin.id,
      action: 'admin.user.role',
      targetType: 'user',
      targetId: user.id,
      details: {
        from: target.role,
        to: input.role,
        assignedSiteIds: siteIds?.map((id) => id.toString()) ?? null,
      },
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

export async function listAdminHotels(query: AdminHotelQueryInput, pagination: Pagination) {
  const where: Prisma.HotelWhereInput = {
    ...(query.verified === undefined ? {} : { licenseVerified: query.verified }),
    ...(query.q
      ? {
          OR: [{ name: { contains: query.q } }, { site: { is: { name: { contains: query.q } } } }],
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

export async function verifyHotel(admin: AuthenticatedUser, hotelId: bigint, verified: boolean) {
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
  days?: Array<{
    id: bigint;
    dayNumber: number;
    date: Date;
    title: string;
    place: string;
    latitude: unknown;
    longitude: unknown;
    startTime: Date | null;
    notes: string | null;
  }>;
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
    days: (event.days ?? []).map((day) => ({
      id: day.id,
      dayNumber: day.dayNumber,
      date: day.date,
      title: day.title,
      place: day.place,
      latitude: day.latitude === null ? null : Number(day.latitude),
      longitude: day.longitude === null ? null : Number(day.longitude),
      startTime: day.startTime,
      notes: day.notes,
    })),
  };
}

export async function listAdminEvents(query: AdminEventQueryInput, pagination: Pagination) {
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
      include: { days: { orderBy: { dayNumber: 'asc' } } },
      orderBy: { startDate: 'desc' },
      skip: pagination.skip,
      take: pagination.take,
    }),
    prisma.event.count({ where }),
  ]);

  return paginated(rows.map(mapAdminEvent), pagination, total);
}

export async function listAdminSites(
  query: AdminSiteQueryInput,
  pagination: Pagination,
) {
  const where = {
    ...(query.q
      ? {
          OR: [
            { name: { contains: query.q } },
            { nameNe: { contains: query.q } },
          ],
        }
      : {}),
  };

  const [rows, total] = await Promise.all([
    prisma.site.findMany({
      where,
      include: { photos: { orderBy: { sortOrder: 'asc' } } },
      orderBy: { name: 'asc' },
      skip: pagination.skip,
      take: pagination.take,
    }),
    prisma.site.count({ where }),
  ]);

  return paginated(
    rows.map((site) => ({
      id: site.id,
      name: site.name,
      nameNe: site.nameNe,
      heritageType: site.heritageType,
      active: site.active,
      photos: site.photos.map((photo) => ({
        id: photo.id,
        url: photo.url,
        sortOrder: photo.sortOrder,
      })),
    })),
    pagination,
    total,
  );
}

export async function replaceSitePhotos(
  admin: AuthenticatedUser,
  siteId: bigint,
  input: ReplaceSitePhotosInput,
) {
  const existing = await prisma.site.findUnique({
    where: { id: siteId },
    select: { id: true },
  });
  if (!existing) throw notFound('SITE_NOT_FOUND', 'That heritage site was not found.');

  return prisma.$transaction(async (tx) => {
    await tx.sitePhoto.deleteMany({ where: { siteId } });
    await tx.sitePhoto.createMany({
      data: input.photos.map((photo, index) => ({
        siteId,
        url: photo.url,
        sortOrder: photo.sortOrder ?? index,
      })),
    });
    await writeAudit(tx, {
      actorId: admin.id,
      action: 'admin.site.photos.update',
      targetType: 'site',
      targetId: siteId,
      details: { count: input.photos.length },
    });
    return tx.site.findUnique({
      where: { id: siteId },
      include: { photos: { orderBy: { sortOrder: 'asc' } } },
    });
  });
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

  if (input.startDate && input.endDate && input.startDate.getTime() > input.endDate.getTime()) {
    throw conflict('INVALID_EVENT_DATES', 'endDate must be on or after startDate.');
  }

  const data: Prisma.EventUpdateInput = { ...input };
  if (input.verifiedBy !== undefined) {
    data.verifiedAt = input.verifiedBy ? new Date() : null;
  }

  const updated = await prisma.$transaction(async (tx) => {
    const event = await tx.event.update({
      where: { id: eventId },
      data,
      include: { days: { orderBy: { dayNumber: 'asc' } } },
    });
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
      actor: row.actor ? { id: row.actor.id, name: row.actor.name, email: row.actor.email } : null,
    })),
    pagination,
    total,
  );
}
