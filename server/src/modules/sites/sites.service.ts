import { ticketCategoryFor } from '../../config/constants';
import type { AppLanguage } from '../../common/utils/i18n';
import { localized } from '../../common/utils/i18n';
import type { Pagination } from '../../common/utils/pagination';
import { paginated } from '../../common/utils/pagination';
import { prisma } from '../../db/prisma';
import { heritageImageForSite } from '../../common/data/heritage-images';
import { notFound } from '../../common/errors/AppError';
import type { z } from 'zod';
import type { siteListQuery } from './sites.schemas';

type SiteQuery = z.infer<typeof siteListQuery>;

const siteSummaryInclude = {
  photos: { orderBy: { sortOrder: 'asc' as const }, take: 1 },
} as const;

function summary(
  site: {
    id: bigint;
    name: string;
    nameNe: string | null;
    description: string;
    descriptionNe: string | null;
    latitude: unknown;
    longitude: unknown;
    address: string | null;
    heritageType: string;
    unescoListed: boolean;
    photos: { url: string }[];
    ticketTypes: { priceNpr: unknown }[];
  },
  lang: AppLanguage,
) {
  const prices = site.ticketTypes.map((ticket) => Number(ticket.priceNpr));
  return {
    id: site.id,
    name: localized(lang, site.name, site.nameNe),
    description: localized(lang, site.description, site.descriptionNe),
    latitude: Number(site.latitude),
    longitude: Number(site.longitude),
    address: site.address,
    heritageType: site.heritageType,
    unescoListed: site.unescoListed,
    photoUrl: site.photos[0]?.url ?? heritageImageForSite(site.name),
    priceFromNpr: prices.length ? Math.min(...prices) : null,
  };
}

export async function listSites(
  countryCode: string,
  lang: AppLanguage,
  query: SiteQuery,
  pagination: Pagination,
) {
  const category = ticketCategoryFor(countryCode);
  const where = {
    active: true,
    ...(query.heritageType ? { heritageType: query.heritageType } : {}),
    ...(query.unescoListed !== undefined ? { unescoListed: query.unescoListed } : {}),
    ...(query.q
      ? {
          OR: [
            { name: { contains: query.q } },
            { nameNe: { contains: query.q } },
            { description: { contains: query.q } },
          ],
        }
      : {}),
  };

  const [rows, total] = await Promise.all([
    prisma.site.findMany({
      where,
      include: {
        ...siteSummaryInclude,
        ticketTypes: {
          where: { active: true, category },
          select: { priceNpr: true },
        },
      },
      orderBy: query.q ? { name: 'asc' } : { createdAt: 'asc' },
      skip: pagination.skip,
      take: pagination.take,
    }),
    prisma.site.count({ where }),
  ]);

  return paginated(
    rows.map((site) => summary(site, lang)),
    pagination,
    total,
  );
}

export async function getSite(id: bigint, countryCode: string, lang: AppLanguage) {
  const category = ticketCategoryFor(countryCode);
  const site = await prisma.site.findFirst({
    where: { id, active: true },
    include: {
      photos: { orderBy: { sortOrder: 'asc' } },
      hotels: {
        orderBy: [{ sponsored: 'desc' }, { name: 'asc' }],
      },
      ticketTypes: {
        where: { active: true, category },
        orderBy: { priceNpr: 'asc' },
      },
    },
  });

  if (!site) throw notFound('SITE_NOT_FOUND', 'That heritage site was not found.');

  return {
    id: site.id,
    name: localized(lang, site.name, site.nameNe),
    nameNe: site.nameNe,
    description: localized(lang, site.description, site.descriptionNe),
    descriptionNe: site.descriptionNe,
    latitude: Number(site.latitude),
    longitude: Number(site.longitude),
    address: site.address,
    heritageType: site.heritageType,
    unescoListed: site.unescoListed,
    photos: site.photos.map((photo) => ({
      id: photo.id,
      url: photo.url,
      sortOrder: photo.sortOrder,
    })),
    hotels: site.hotels.map((hotel) => ({
      id: hotel.id,
      name: hotel.name,
      hotelType: hotel.hotelType,
      starGrade: hotel.starGrade,
      locallyOwned: hotel.locallyOwned,
      sponsored: hotel.sponsored,
      licenseVerified: hotel.licenseVerified,
      contact: hotel.contact,
      url: hotel.url,
    })),
    ticketTypes: site.ticketTypes.map((ticket) => ({
      id: ticket.id,
      name: ticket.name,
      category: ticket.category,
      priceNpr: Number(ticket.priceNpr),
      dailyCapacity: ticket.dailyCapacity,
    })),
    priceFromNpr: site.ticketTypes.length
      ? Math.min(...site.ticketTypes.map((ticket) => Number(ticket.priceNpr)))
      : null,
  };
}

export async function getSiteTicketTypes(id: bigint, countryCode: string) {
  const category = ticketCategoryFor(countryCode);
  const site = await prisma.site.findFirst({ where: { id, active: true }, select: { id: true } });
  if (!site) throw notFound('SITE_NOT_FOUND', 'That heritage site was not found.');

  const tickets = await prisma.ticketType.findMany({
    where: { siteId: id, active: true, category },
    orderBy: { priceNpr: 'asc' },
  });

  return tickets.map((ticket) => ({
    id: ticket.id,
    name: ticket.name,
    category: ticket.category,
    priceNpr: Number(ticket.priceNpr),
    dailyCapacity: ticket.dailyCapacity,
  }));
}

export async function getSiteHotels(id: bigint) {
  const site = await prisma.site.findFirst({ where: { id, active: true }, select: { id: true } });
  if (!site) throw notFound('SITE_NOT_FOUND', 'That heritage site was not found.');

  const hotels = await prisma.hotel.findMany({
    where: { siteId: id },
    orderBy: [{ sponsored: 'desc' }, { name: 'asc' }],
  });

  return hotels.map((hotel) => ({
    id: hotel.id,
    name: hotel.name,
    hotelType: hotel.hotelType,
    starGrade: hotel.starGrade,
    locallyOwned: hotel.locallyOwned,
    sponsored: hotel.sponsored,
    licenseVerified: hotel.licenseVerified,
    contact: hotel.contact,
    url: hotel.url,
  }));
}
