import type { z } from 'zod';
import { prisma } from '../../db/prisma';
import type { AppLanguage } from '../../common/utils/i18n';
import { localized } from '../../common/utils/i18n';
import type { searchQuery } from './search.schemas';

type SearchInput = z.infer<typeof searchQuery>;

export async function search(lang: AppLanguage, input: SearchInput) {
  const { q, limit, type } = input;
  const results: Array<Record<string, unknown>> = [];

  if (type === 'all' || type === 'site') {
    const sites = await prisma.site.findMany({
      where: {
        active: true,
        OR: [
          { name: { contains: q, mode: 'insensitive' } },
          { nameNe: { contains: q, mode: 'insensitive' } },
          { description: { contains: q, mode: 'insensitive' } },
          { address: { contains: q, mode: 'insensitive' } },
        ],
      },
      include: { photos: { orderBy: { sortOrder: 'asc' }, take: 1 } },
      orderBy: { name: 'asc' },
      take: limit,
    });
    results.push(
      ...sites.map((site) => ({
        type: 'site',
        id: site.id,
        title: localized(lang, site.name, site.nameNe),
        subtitle: site.address,
        meta: { heritageType: site.heritageType, unescoListed: site.unescoListed },
        photoUrl: site.photos[0]?.url ?? null,
      })),
    );
  }

  if (type === 'all' || type === 'route') {
    const routes = await prisma.route.findMany({
      where: {
        active: true,
        OR: [
          { name: { contains: q, mode: 'insensitive' } },
          { nameNe: { contains: q, mode: 'insensitive' } },
          { region: { contains: q, mode: 'insensitive' } },
          { description: { contains: q, mode: 'insensitive' } },
        ],
      },
      orderBy: { name: 'asc' },
      take: limit,
    });
    results.push(
      ...routes.map((route) => ({
        type: 'route',
        id: route.id,
        title: localized(lang, route.name, route.nameNe),
        subtitle: route.region,
        meta: { difficulty: route.difficulty, durationDays: route.durationDays },
        photoUrl: null,
      })),
    );
  }

  if (type === 'all' || type === 'event') {
    const events = await prisma.event.findMany({
      where: {
        active: true,
        OR: [
          { name: { contains: q, mode: 'insensitive' } },
          { nameNe: { contains: q, mode: 'insensitive' } },
          { description: { contains: q, mode: 'insensitive' } },
          { city: { contains: q, mode: 'insensitive' } },
        ],
      },
      orderBy: { startDate: 'asc' },
      take: limit,
    });
    results.push(
      ...events.map((event) => ({
        type: 'event',
        id: event.id,
        title: localized(lang, event.name, event.nameNe),
        subtitle: `${event.city} · ${event.nepaliDateText}`,
        meta: {
          startDate: event.startDate,
          endDate: event.endDate,
          verified: Boolean(event.verifiedBy && event.verifiedAt),
        },
        photoUrl: null,
      })),
    );
  }

  return { data: results, total: results.length };
}
