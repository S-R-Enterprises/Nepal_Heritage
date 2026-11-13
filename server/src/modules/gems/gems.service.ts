import type { z } from 'zod';
import type { Prisma } from '@prisma/client';
import type { Pagination } from '../../common/utils/pagination';
import { paginated } from '../../common/utils/pagination';
import { prisma } from '../../db/prisma';
import { forbidden, notFound } from '../../common/errors/AppError';
import type { AuthenticatedUser } from '../../common/types/auth';
import type { createGemSchema, gemListQuery } from './gems.schemas';

type GemQuery = z.infer<typeof gemListQuery>;
type CreateGemInput = z.infer<typeof createGemSchema>;

const gemInclude = {
  photos: { select: { id: true, url: true } },
  submitter: { select: { id: true, name: true, nickname: true } },
} as const;

function mapGem(gem: {
  id: bigint;
  name: string;
  description: string;
  category: string;
  latitude: unknown;
  longitude: unknown;
  status: string;
  reviewNote: string | null;
  createdAt: Date;
  photos: { id: bigint; url: string }[];
  submitter: { id: bigint; name: string; nickname: string | null };
}) {
  return {
    id: gem.id,
    name: gem.name,
    description: gem.description,
    category: gem.category,
    latitude: Number(gem.latitude),
    longitude: Number(gem.longitude),
    status: gem.status,
    reviewNote: gem.reviewNote,
    createdAt: gem.createdAt,
    photos: gem.photos,
    submittedBy: gem.submitter.nickname ?? gem.submitter.name,
  };
}

function distanceKm(aLat: number, aLng: number, bLat: number, bLng: number): number {
  const toRad = (value: number) => (value * Math.PI) / 180;
  const earth = 6371;
  const dLat = toRad(bLat - aLat);
  const dLng = toRad(bLng - aLng);
  const h =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(aLat)) * Math.cos(toRad(bLat)) * Math.sin(dLng / 2) ** 2;
  return 2 * earth * Math.asin(Math.sqrt(h));
}

export async function listGems(query: GemQuery, pagination: Pagination) {
  const where: Prisma.GemWhereInput = {
    status: 'approved',
    ...(query.category ? { category: query.category } : {}),
    ...(query.q
      ? {
          OR: [
            { name: { contains: query.q } },
            { description: { contains: query.q } },
          ],
        }
      : {}),
  };

  if (query.lat !== undefined && query.lng !== undefined) {
    const candidates = await prisma.gem.findMany({
      where,
      include: gemInclude,
      orderBy: { createdAt: 'desc' },
      take: 200,
    });
    const withDistance = candidates
      .map((gem) => ({
        gem,
        distanceKm:
          Math.round(
            distanceKm(query.lat!, query.lng!, Number(gem.latitude), Number(gem.longitude)) * 10,
          ) / 10,
      }))
      .filter((item) => item.distanceKm <= query.radiusKm)
      .sort((a, b) => a.distanceKm - b.distanceKm);

    const page = withDistance.slice(pagination.skip, pagination.skip + pagination.take);
    return paginated(
      page.map((item) => ({ ...mapGem(item.gem), distanceKm: item.distanceKm })),
      pagination,
      withDistance.length,
    );
  }

  const [rows, total] = await Promise.all([
    prisma.gem.findMany({
      where,
      include: gemInclude,
      orderBy: { createdAt: 'desc' },
      skip: pagination.skip,
      take: pagination.take,
    }),
    prisma.gem.count({ where }),
  ]);

  return paginated(rows.map(mapGem), pagination, total);
}

export async function latestApprovedGems(take: number) {
  const rows = await prisma.gem.findMany({
    where: { status: 'approved' },
    include: gemInclude,
    orderBy: { createdAt: 'desc' },
    take,
  });
  return rows.map(mapGem);
}

export async function getGem(id: bigint, user: AuthenticatedUser) {
  const gem = await prisma.gem.findUnique({ where: { id }, include: gemInclude });
  if (!gem) throw notFound('GEM_NOT_FOUND', 'That hidden gem was not found.');

  const isOwner = gem.submitter.id === user.id;
  if (gem.status !== 'approved' && !isOwner && user.role !== 'admin') {
    throw notFound('GEM_NOT_FOUND', 'That hidden gem was not found.');
  }
  return mapGem(gem);
}

export async function createGem(userId: bigint, input: CreateGemInput) {
  const gem = await prisma.gem.create({
    data: {
      submittedBy: userId,
      name: input.name,
      description: input.description,
      category: input.category,
      latitude: input.latitude,
      longitude: input.longitude,
      status: 'pending',
      photos: input.photos.length ? { create: input.photos.map((url) => ({ url })) } : undefined,
    },
    include: gemInclude,
  });
  return mapGem(gem);
}

export async function myGems(userId: bigint) {
  const rows = await prisma.gem.findMany({
    where: { submittedBy: userId },
    include: gemInclude,
    orderBy: { createdAt: 'desc' },
  });
  return rows.map(mapGem);
}

export function assertCanReview(user: AuthenticatedUser) {
  if (user.role !== 'admin') throw forbidden('FORBIDDEN', 'Only admins can review gems.');
}
