import type { z } from 'zod';
import type { AppLanguage } from '../../common/utils/i18n';
import { localized } from '../../common/utils/i18n';
import type { Pagination } from '../../common/utils/pagination';
import { paginated } from '../../common/utils/pagination';
import { prisma } from '../../db/prisma';
import { heritageImageForTrek } from '../../common/data/heritage-images';
import { notFound } from '../../common/errors/AppError';
import type { routeListQuery } from './treks.schemas';

type RouteQuery = z.infer<typeof routeListQuery>;

function mapRoute(
  route: {
    id: bigint;
    name: string;
    nameNe: string | null;
    region: string;
    difficulty: 'easy' | 'moderate' | 'hard';
    durationDays: number;
    description: string;
    coverUrl?: string | null;
    nearestSiteId: bigint | null;
    nearestSite?: { id: bigint; name: string; nameNe: string | null } | null;
  },
  lang: AppLanguage,
) {
  return {
    id: route.id,
    name: localized(lang, route.name, route.nameNe),
    region: route.region,
    difficulty: route.difficulty,
    durationDays: route.durationDays,
    description: route.description,
    coverUrl: route.coverUrl ?? heritageImageForTrek(route.name),
    nearestSite: route.nearestSite
      ? {
          id: route.nearestSite.id,
          name: localized(lang, route.nearestSite.name, route.nearestSite.nameNe),
        }
      : null,
  };
}

export async function listRoutes(lang: AppLanguage, query: RouteQuery, pagination: Pagination) {
  const where = {
    active: true,
    ...(query.region ? { region: { contains: query.region } } : {}),
    ...(query.difficulty ? { difficulty: query.difficulty } : {}),
    ...(query.q
      ? {
          OR: [
            { name: { contains: query.q } },
            { nameNe: { contains: query.q } },
            { region: { contains: query.q } },
            { description: { contains: query.q } },
          ],
        }
      : {}),
  };

  const [rows, total] = await Promise.all([
    prisma.route.findMany({
      where,
      include: { nearestSite: { select: { id: true, name: true, nameNe: true } } },
      orderBy: [{ durationDays: 'asc' }, { name: 'asc' }],
      skip: pagination.skip,
      take: pagination.take,
    }),
    prisma.route.count({ where }),
  ]);

  return paginated(
    rows.map((route) => mapRoute(route, lang)),
    pagination,
    total,
  );
}

export async function getRoute(id: bigint, lang: AppLanguage) {
  const route = await prisma.route.findFirst({
    where: { id, active: true },
    include: { nearestSite: { select: { id: true, name: true, nameNe: true } } },
  });
  if (!route) throw notFound('ROUTE_NOT_FOUND', 'That trekking route was not found.');
  return mapRoute(route, lang);
}
