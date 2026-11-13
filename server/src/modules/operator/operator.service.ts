import { Prisma } from '@prisma/client';
import { conflict, forbidden, notFound } from '../../common/errors/AppError';
import type { AuthenticatedUser } from '../../common/types/auth';
import type { Pagination } from '../../common/utils/pagination';
import { paginated } from '../../common/utils/pagination';
import { writeAudit } from '../../common/utils/audit';
import { prisma } from '../../db/prisma';
import { canManageSite } from './operator.rules';
import type {
  CreateTicketTypeInput,
  OperatorScanQueryInput,
  UpdateOperatorSiteInput,
  UpdateTicketTypeInput,
} from './operator.schemas';

const operatorSiteInclude = {
  photos: { orderBy: { sortOrder: 'asc' }, take: 1, select: { url: true } },
  ticketTypes: { orderBy: [{ category: 'asc' }, { priceNpr: 'asc' }] },
} satisfies Prisma.SiteInclude;

type SiteRow = Prisma.SiteGetPayload<{ include: typeof operatorSiteInclude }>;

function startOfUtcDay(now = new Date()): Date {
  return new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
}

function actionFor(user: AuthenticatedUser, action: string): string {
  return `${user.role === 'admin' ? 'admin' : 'operator'}.${action}`;
}

export function mapOperatorTicketType(ticket: {
  id: bigint;
  name: string;
  category: string;
  priceNpr: unknown;
  dailyCapacity: number | null;
  active: boolean;
}) {
  return {
    id: ticket.id,
    name: ticket.name,
    category: ticket.category,
    priceNpr: Number(ticket.priceNpr),
    dailyCapacity: ticket.dailyCapacity,
    active: ticket.active,
  };
}

function mapOperatorSite(
  site: SiteRow,
  counts: { visitsToday: number; visitsTotal: number },
) {
  return {
    id: site.id,
    name: site.name,
    nameNe: site.nameNe,
    description: site.description,
    descriptionNe: site.descriptionNe,
    address: site.address,
    heritageType: site.heritageType,
    unescoListed: site.unescoListed,
    active: site.active,
    photoUrl: site.photos[0]?.url ?? null,
    visitsToday: counts.visitsToday,
    visitsTotal: counts.visitsTotal,
    ticketTypes: site.ticketTypes.map(mapOperatorTicketType),
  };
}

async function visitCounts(siteIds: bigint[]) {
  if (siteIds.length === 0) {
    return { today: new Map<string, number>(), total: new Map<string, number>() };
  }

  const [todayRows, totalRows] = await Promise.all([
    prisma.visit.groupBy({
      by: ['siteId'],
      where: { siteId: { in: siteIds }, visitedAt: { gte: startOfUtcDay() } },
      _count: { _all: true },
    }),
    prisma.visit.groupBy({
      by: ['siteId'],
      where: { siteId: { in: siteIds } },
      _count: { _all: true },
    }),
  ]);

  return {
    today: new Map(todayRows.map((row) => [row.siteId.toString(), row._count._all])),
    total: new Map(totalRows.map((row) => [row.siteId.toString(), row._count._all])),
  };
}

export async function listManagedSites(user: AuthenticatedUser) {
  const sites = await prisma.site.findMany({
    where:
      user.role === 'admin'
        ? {}
        : { operatorSites: { some: { userId: user.id } } },
    include: operatorSiteInclude,
    orderBy: { name: 'asc' },
  });

  const counts = await visitCounts(sites.map((site) => site.id));
  return sites.map((site) =>
    mapOperatorSite(site, {
      visitsToday: counts.today.get(site.id.toString()) ?? 0,
      visitsTotal: counts.total.get(site.id.toString()) ?? 0,
    }),
  );
}

async function ownedSiteIds(userId: bigint): Promise<bigint[]> {
  const rows = await prisma.operatorSite.findMany({
    where: { userId },
    select: { siteId: true },
  });
  return rows.map((row) => row.siteId);
}

export async function assertSiteAccess(user: AuthenticatedUser, siteId: bigint) {
  if (user.role === 'admin') return;
  if (canManageSite(user.role, await ownedSiteIds(user.id), siteId)) return;
  throw forbidden('SITE_NOT_MANAGED', 'You do not manage that site.');
}

async function siteAfterChange(siteId: bigint) {
  const site = await prisma.site.findUnique({
    where: { id: siteId },
    include: operatorSiteInclude,
  });
  if (!site) throw notFound('SITE_NOT_FOUND', 'That heritage site was not found.');
  const counts = await visitCounts([site.id]);
  return mapOperatorSite(site, {
    visitsToday: counts.today.get(site.id.toString()) ?? 0,
    visitsTotal: counts.total.get(site.id.toString()) ?? 0,
  });
}

export async function updateManagedSite(
  user: AuthenticatedUser,
  siteId: bigint,
  input: UpdateOperatorSiteInput,
) {
  await assertSiteAccess(user, siteId);

  const updated = await prisma.$transaction(async (tx) => {
    const site = await tx.site.update({ where: { id: siteId }, data: input });
    await writeAudit(tx, {
      actorId: user.id,
      action: actionFor(user, 'site.update'),
      targetType: 'site',
      targetId: site.id,
      details: { fields: Object.keys(input) },
    });
    return site;
  });

  return siteAfterChange(updated.id);
}

export async function listTicketTypes(user: AuthenticatedUser, siteId: bigint) {
  await assertSiteAccess(user, siteId);
  const rows = await prisma.ticketType.findMany({
    where: { siteId },
    orderBy: [{ category: 'asc' }, { priceNpr: 'asc' }],
  });
  return rows.map(mapOperatorTicketType);
}

function ticketTypeConflict(error: unknown): never {
  if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === 'P2002') {
    throw conflict(
      'TICKET_TYPE_EXISTS',
      'A ticket type with that name and category already exists for this site.',
    );
  }
  throw error;
}

export async function createTicketType(
  user: AuthenticatedUser,
  siteId: bigint,
  input: CreateTicketTypeInput,
) {
  await assertSiteAccess(user, siteId);

  try {
    return await prisma.$transaction(async (tx) => {
      const ticket = await tx.ticketType.create({
        data: {
          siteId,
          name: input.name,
          category: input.category,
          priceNpr: input.priceNpr,
          dailyCapacity: input.dailyCapacity ?? null,
          active: input.active ?? true,
        },
      });
      await writeAudit(tx, {
        actorId: user.id,
        action: actionFor(user, 'ticket_type.create'),
        targetType: 'ticket_type',
        targetId: ticket.id,
        details: {
          siteId: siteId.toString(),
          category: ticket.category,
          priceNpr: Number(ticket.priceNpr),
        },
      });
      return mapOperatorTicketType(ticket);
    });
  } catch (error) {
    return ticketTypeConflict(error);
  }
}

export async function updateTicketType(
  user: AuthenticatedUser,
  ticketTypeId: bigint,
  input: UpdateTicketTypeInput,
) {
  const existing = await prisma.ticketType.findUnique({ where: { id: ticketTypeId } });
  if (!existing) throw notFound('TICKET_TYPE_NOT_FOUND', 'That ticket type was not found.');
  await assertSiteAccess(user, existing.siteId);

  try {
    return await prisma.$transaction(async (tx) => {
      const ticket = await tx.ticketType.update({ where: { id: ticketTypeId }, data: input });
      await writeAudit(tx, {
        actorId: user.id,
        action: actionFor(user, 'ticket_type.update'),
        targetType: 'ticket_type',
        targetId: ticket.id,
        details: { siteId: ticket.siteId.toString(), fields: Object.keys(input) },
      });
      return mapOperatorTicketType(ticket);
    });
  } catch (error) {
    return ticketTypeConflict(error);
  }
}

export async function listOperatorScans(
  user: AuthenticatedUser,
  query: OperatorScanQueryInput,
  pagination: Pagination,
) {
  const siteFilter: Prisma.SiteWhereInput = {};
  if (user.role !== 'admin') {
    siteFilter.operatorSites = { some: { userId: user.id } };
  }
  if (query.siteId) siteFilter.id = query.siteId;

  const where: Prisma.TicketWhereInput = {
    status: 'used',
    ...(Object.keys(siteFilter).length
      ? { bookingItem: { ticketType: { site: siteFilter } } }
      : {}),
  };

  const [rows, total] = await Promise.all([
    prisma.ticket.findMany({
      where,
      include: {
        bookingItem: {
          include: {
            ticketType: { include: { site: true } },
            booking: { include: { user: { select: { name: true, nickname: true } } } },
          },
        },
        scanner: { select: { id: true, name: true } },
      },
      orderBy: { usedAt: 'desc' },
      skip: pagination.skip,
      take: pagination.take,
    }),
    prisma.ticket.count({ where }),
  ]);

  return paginated(
    rows.map((ticket) => {
      const site = ticket.bookingItem.ticketType.site;
      const visitor = ticket.bookingItem.booking.user;
      return {
        ticketId: ticket.id,
        usedAt: ticket.usedAt,
        visitorName: visitor.nickname ?? visitor.name,
        siteId: site.id,
        siteName: site.name,
        siteNameNe: site.nameNe,
        ticketTypeName: ticket.bookingItem.ticketType.name,
        scannedByName: ticket.scanner?.name ?? null,
      };
    }),
    pagination,
    total,
  );
}
