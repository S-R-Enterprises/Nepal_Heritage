import type { z } from 'zod';
import type { Prisma } from '@prisma/client';
import type { AppLanguage } from '../../common/utils/i18n';
import { localized } from '../../common/utils/i18n';
import type { Pagination } from '../../common/utils/pagination';
import { paginated } from '../../common/utils/pagination';
import { prisma } from '../../db/prisma';
import { heritageImageForEvent } from '../../common/data/heritage-images';
import { notFound } from '../../common/errors/AppError';
import type { eventListQuery } from './events.schemas';

type EventQuery = z.infer<typeof eventListQuery>;

function startOfToday(): Date {
  const now = new Date();
  return new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
}

function eventWhere(query: EventQuery): Prisma.EventWhereInput {
  const today = startOfToday();
  const when = query.when;

  return {
    active: true,
    ...(query.city ? { city: { contains: query.city } } : {}),
    ...(query.q
      ? {
          OR: [
            { name: { contains: query.q } },
            { nameNe: { contains: query.q } },
            { description: { contains: query.q } },
            { city: { contains: query.q } },
          ],
        }
      : {}),
    ...(when === 'upcoming' ? { startDate: { gte: today } } : {}),
    ...(when === 'now' ? { startDate: { lte: today }, endDate: { gte: today } } : {}),
    ...(when === 'past' ? { endDate: { lt: today } } : {}),
  };
}

export function mapEvent(
  event: {
    id: bigint;
    name: string;
    nameNe: string | null;
    description: string;
    startDate: Date;
    endDate: Date;
    nepaliDateText: string;
    city: string;
    coverUrl?: string | null;
    verifiedBy: string | null;
    verifiedAt: Date | null;
    days?: {
      id: bigint;
      dayNumber: number;
      date: Date;
      title: string;
      place: string;
      latitude: unknown;
      longitude: unknown;
      startTime: Date | null;
      notes: string | null;
    }[];
  },
  lang: AppLanguage,
) {
  return {
    id: event.id,
    name: localized(lang, event.name, event.nameNe),
    description: event.description,
    startDate: event.startDate,
    endDate: event.endDate,
    nepaliDateText: event.nepaliDateText,
    city: event.city,
    coverUrl: event.coverUrl ?? heritageImageForEvent(event.name),
    verified: Boolean(event.verifiedBy && event.verifiedAt),
    verifiedBy: event.verifiedBy,
    verifiedAt: event.verifiedAt,
    days: event.days?.map((day) => ({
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

export async function listEvents(lang: AppLanguage, query: EventQuery, pagination: Pagination) {
  const where = eventWhere(query);
  const [rows, total] = await Promise.all([
    prisma.event.findMany({
      where,
      orderBy: query.when === 'past' ? [{ startDate: 'desc' }] : [{ startDate: 'asc' }],
      skip: pagination.skip,
      take: pagination.take,
    }),
    prisma.event.count({ where }),
  ]);

  return paginated(
    rows.map((event) => mapEvent(event, lang)),
    pagination,
    total,
  );
}

export async function getEvent(id: bigint, lang: AppLanguage) {
  const event = await prisma.event.findFirst({
    where: { id, active: true },
    include: { days: { orderBy: { dayNumber: 'asc' } } },
  });
  if (!event) throw notFound('EVENT_NOT_FOUND', 'That festival was not found.');
  return mapEvent(event, lang);
}
