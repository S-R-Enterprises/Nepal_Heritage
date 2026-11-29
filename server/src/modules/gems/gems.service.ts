import { Prisma, type GemStatus } from '@prisma/client';
import type { z } from 'zod';
import { writeAudit } from '../../common/utils/audit';
import type { Pagination } from '../../common/utils/pagination';
import { paginated } from '../../common/utils/pagination';
import { prisma } from '../../db/prisma';
import { badRequest, conflict, forbidden, notFound } from '../../common/errors/AppError';
import type { AuthenticatedUser } from '../../common/types/auth';
import {
  GEM_NEPAL,
  resolvedGemFields,
  type CreateGemInput,
  type gemListQuery,
} from './gems.schemas';
import {
  checkGemPhoto,
  deleteGemStorageObjects,
  isStorageConfigured,
  privatePhotoUrlFor,
} from '../uploads/uploads.service';

type GemQuery = z.infer<typeof gemListQuery>;

const gemInclude = {
  photos: {
    select: {
      id: true,
      url: true,
      storageKey: true,
      processedKey: true,
      status: true,
    },
  },
  submitter: { select: { id: true, name: true, nickname: true } },
  isSacred: true,
} as const;

type GemRow = Prisma.GemGetPayload<{ include: typeof gemInclude }>;

interface MapGemOptions {
  /** Owners and admins may see photos that are still being processed. */
  includePendingPhotos?: boolean;
  /** Public responses round pins for gems flagged as sacred or private. */
  roundSensitiveCoordinates?: boolean;
}

/**
 * Rounding to three decimals is roughly a 100 m grid in Nepal. The exact pin
 * stays in the database for the editor and for the owner's own submission list.
 */
export function publicCoordinate(value: unknown): number {
  return Math.round(Number(value) * 1000) / 1000;
}

export function isSensitiveGem(gem: { flags?: string[] | null; isSacred?: boolean | null }): boolean {
  return Boolean(gem.isSacred || gem.flags?.includes('sacred_or_private'));
}

/** Never expose a private incoming object as a public photo URL. */
export function publicPhotos(
  photos: { id: bigint; url: string; storageKey?: string | null; status?: string | null }[],
): { id: bigint; url: string }[] {
  return photos
    .filter((photo) => !photo.storageKey || photo.status === 'ready')
    .map((photo) => ({ id: photo.id, url: photo.url }));
}

export function mapGem(
  gem: {
    id: bigint;
    name: string;
    description: string;
    category: string;
    latitude: unknown;
    longitude: unknown;
    status: string;
    reviewNote: string | null;
    createdAt: Date;
    clientUuid?: string | null;
    flags?: string[] | null;
    publishedAt?: Date | null;
    isSacred?: boolean | null;
    photos: {
      id: bigint;
      url: string;
      storageKey?: string | null;
      status?: string | null;
    }[];
    submitter: { id: bigint; name: string; nickname: string | null };
  },
  options: MapGemOptions = {},
) {
  const sensitive =
    options.roundSensitiveCoordinates !== false && isSensitiveGem(gem);
  const photos =
    options.includePendingPhotos === true
      ? gem.photos.map((photo) => ({ id: photo.id, url: photo.url }))
      : publicPhotos(gem.photos);

  return {
    id: gem.id,
    name: gem.name,
    description: gem.description,
    category: gem.category,
    latitude: sensitive ? publicCoordinate(gem.latitude) : Number(gem.latitude),
    longitude: sensitive ? publicCoordinate(gem.longitude) : Number(gem.longitude),
    status: gem.status,
    reviewNote: gem.reviewNote,
    createdAt: gem.createdAt,
    photos,
    submittedBy: gem.submitter.nickname ?? gem.submitter.name,
    // Additive fields for the offline sync/status chip.
    localUuid: gem.clientUuid ?? null,
    flags: gem.flags ?? [],
    publishedAt: gem.publishedAt ?? null,
  };
}

/** Haversine distance in metres; shared by flag computation and tests. */
export function distanceMeters(
  aLat: number,
  aLng: number,
  bLat: number,
  bLng: number,
): number {
  const toRad = (value: number) => (value * Math.PI) / 180;
  const radius = 6_371_000;
  const dLat = toRad(bLat - aLat);
  const dLng = toRad(bLng - aLng);
  const h =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(aLat)) * Math.cos(toRad(bLat)) * Math.sin(dLng / 2) ** 2;
  return 2 * radius * Math.asin(Math.min(1, Math.sqrt(h)));
}

function distanceKm(aLat: number, aLng: number, bLat: number, bLng: number): number {
  return distanceMeters(aLat, aLng, bLat, bLng) / 1000;
}

export interface GemFlagInput {
  latitude: number;
  longitude: number;
  originalLatitude: number;
  originalLongitude: number;
  accuracyM: number | null;
  capturedAt: Date | null;
  isMocked: boolean;
  isSacred: boolean;
}

/** Suspicion flags shown to the editor; "near_duplicate" is added by the job. */
export function computeGemFlags(input: GemFlagInput, now = new Date()): string[] {
  const flags: string[] = [];
  if (input.isMocked) flags.push('mocked_location');
  if (input.accuracyM !== null && input.accuracyM > 30) flags.push('low_accuracy');
  if (
    distanceMeters(
      input.latitude,
      input.longitude,
      input.originalLatitude,
      input.originalLongitude,
    ) > 500
  ) {
    flags.push('moved_pin_far');
  }
  if (input.capturedAt && now.getTime() - input.capturedAt.getTime() > 3 * 86_400_000) {
    flags.push('old_capture');
  }
  if (input.isSacred) flags.push('sacred_or_private');
  return flags;
}

/** Reject impossible capture times (clock ahead or a years-old photo). */
export function assertCaptureTime(capturedAt: Date | null, now = new Date()): void {
  if (!capturedAt || Number.isNaN(capturedAt.getTime())) {
    throw badRequest('BAD_TIME', 'The capture time is not valid.');
  }
  const delta = now.getTime() - capturedAt.getTime();
  if (delta < -5 * 60_000 || delta > 30 * 86_400_000) {
    throw badRequest('BAD_TIME', 'The capture time is not valid.');
  }
}

/** A key must live under this user's private incoming prefix. */
export function assertGemPhotoKeys(userId: bigint, localUuid: string, keys: string[]): void {
  if (keys.length < 1 || keys.length > 3) {
    throw badRequest('BAD_PHOTO_KEY', 'Send between 1 and 3 photos.');
  }
  const prefix = `gems/incoming/${userId.toString()}/${localUuid}/`;
  if (keys.some((key) => !key.startsWith(prefix))) {
    throw badRequest('BAD_PHOTO_KEY', 'A photo key was not issued for this submission.');
  }
}

async function verifyUploadedPhotos(keys: string[]): Promise<void> {
  // Without storage credentials (local dev/tests) the S3 check cannot run.
  if (!isStorageConfigured()) return;
  for (const key of keys) {
    const problem = await checkGemPhoto(key);
    if (problem === 'photo_missing') {
      throw badRequest('PHOTO_MISSING', 'A photo has not been uploaded yet.');
    }
    if (problem === 'photo_wrong_type') {
      throw badRequest('PHOTO_WRONG_TYPE', 'Photos must be JPEG images.');
    }
    if (problem === 'photo_too_large') {
      throw badRequest('PHOTO_TOO_LARGE', 'A photo is larger than 6 MB.');
    }
  }
}

export async function listGems(query: GemQuery, pagination: Pagination) {
  const where: Prisma.GemWhereInput = {
    status: 'approved',
    ...(query.category ? { category: query.category } : {}),
    ...(query.q
      ? {
          OR: [{ name: { contains: query.q } }, { description: { contains: query.q } }],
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

  return paginated(
    rows.map((gem) => mapGem(gem)),
    pagination,
    total,
  );
}

export async function latestApprovedGems(take: number) {
  const rows = await prisma.gem.findMany({
    where: { status: 'approved' },
    include: gemInclude,
    orderBy: { createdAt: 'desc' },
    take,
  });
  return rows.map((gem) => mapGem(gem));
}

export async function getGem(id: bigint, user: AuthenticatedUser) {
  const gem = await prisma.gem.findUnique({ where: { id }, include: gemInclude });
  if (!gem) throw notFound('GEM_NOT_FOUND', 'That hidden gem was not found.');

  const isOwner = gem.submitter.id === user.id;
  const isPrivileged = isOwner || user.role === 'admin';
  if (gem.status !== 'approved' && !isPrivileged) {
    throw notFound('GEM_NOT_FOUND', 'That hidden gem was not found.');
  }
  return mapGem(gem, {
    includePendingPhotos: isPrivileged,
    roundSensitiveCoordinates: !isPrivileged,
  });
}

/** Legacy/manual path: unchanged response shape and no idempotency key. */
export async function createGem(userId: bigint, input: CreateGemInput) {
  const fields = resolvedGemFields(input);
  const gem: GemRow = await prisma.gem.create({
    data: {
      submittedBy: userId,
      name: fields.name,
      description: fields.description,
      category: fields.category,
      latitude: fields.latitude,
      longitude: fields.longitude,
      status: 'pending',
      source: fields.source,
      photos: fields.legacyPhotos.length
        ? { create: fields.legacyPhotos.map((url) => ({ url })) }
        : undefined,
    },
    include: gemInclude,
  });
  return mapGem(gem, { includePendingPhotos: true, roundSensitiveCoordinates: false });
}

export interface GemCreateResult {
  id: bigint;
  status: GemStatus;
  created: boolean;
}

/**
 * Camera-first create. The database unique index (submitted_by, client_uuid)
 * is the source of truth: a replay returns the existing id with created=false
 * so the controller can answer 409 without creating a duplicate.
 */
export async function createIdempotentGem(
  userId: bigint,
  input: CreateGemInput,
  clientUuid: string,
  now = new Date(),
): Promise<GemCreateResult> {
  const fields = resolvedGemFields(input);

  if (fields.source !== 'manual') {
    assertCaptureTime(fields.capturedAt, now);
    // Convex uploads arrive as public HTTPS URLs in fields.legacyPhotos.
    // Old queued clients may still send S3 keys; those keep the S3 checks.
    if (fields.photoKeys.length) {
      assertGemPhotoKeys(userId, clientUuid, fields.photoKeys);
      await verifyUploadedPhotos(fields.photoKeys);
    }
  }

  const flags = computeGemFlags(fields, now);
  const flagSql = flags.length
    ? Prisma.sql`ARRAY[${Prisma.join(flags.map((flag) => Prisma.sql`${flag}`))}]::text[]`
    : Prisma.sql`ARRAY[]::text[]`;

  return prisma.$transaction(async (tx) => {
    const inserted = await tx.$executeRaw`
      INSERT INTO gems (
        submitted_by, client_uuid, name, description, category,
        latitude, longitude, status, original_latitude, original_longitude,
        accuracy_m, captured_at, is_mocked, is_sacred, source, flags
      ) VALUES (
        ${userId}, ${clientUuid}::uuid, ${fields.name}, ${fields.description},
        ${fields.category}::"GemCategory", ${fields.latitude}, ${fields.longitude},
        'pending'::"GemStatus", ${fields.originalLatitude}, ${fields.originalLongitude},
        ${fields.accuracyM}, ${fields.capturedAt}, ${fields.isMocked},
        ${fields.isSacred}, ${fields.source}, ${flagSql}
      )
      ON CONFLICT (submitted_by, client_uuid) DO NOTHING`;

    const rows = await tx.$queryRaw<{ id: bigint; status: GemStatus }[]>`
      SELECT id, status FROM gems
      WHERE submitted_by = ${userId} AND client_uuid = ${clientUuid}::uuid`;

    const row = rows[0];
    if (!row) throw new Error('Idempotent gem insert produced no row.');

    // An existing gem keeps its editor-adjusted flags and review status.
    if (inserted === 0) return { id: row.id, status: row.status, created: false };

    const photoRows = [
      ...fields.photoKeys.map((key) => ({
        gemId: row.id,
        // Incoming R2 objects stay private. The processing job replaces this
        // marker with a public CDN URL only after the cleaned copy is ready.
        url: privatePhotoUrlFor(key),
        storageKey: key,
        status: 'incoming',
      })),
      // Convex uploads already arrive as public HTTPS URLs.
      ...fields.legacyPhotos.map((url) => ({
        gemId: row.id,
        url,
        status: 'ready',
      })),
    ];
    if (photoRows.length > 0) {
      await tx.gemPhoto.createMany({ data: photoRows });
    }
    await tx.gemStatusEvent.create({
      data: { gemId: row.id, fromStatus: null, toStatus: 'pending' },
    });
    return { id: row.id, status: row.status, created: true };
  });
}

/** Compact status projection used by the app to reconcile offline rows. */
export async function mineGems(userId: bigint) {
  const rows = await prisma.gem.findMany({
    where: { submittedBy: userId },
    orderBy: { createdAt: 'desc' },
    take: 200,
    select: {
      id: true,
      clientUuid: true,
      status: true,
      reviewNote: true,
      publishedAt: true,
      flags: true,
    },
  });
  return rows.map((row) => ({
    id: row.id,
    localUuid: row.clientUuid,
    status: row.status,
    reviewNote: row.reviewNote,
    publishedAt: row.publishedAt,
    flags: row.flags,
  }));
}

export async function myGems(userId: bigint) {
  const rows = await prisma.gem.findMany({
    where: { submittedBy: userId },
    include: gemInclude,
    orderBy: { createdAt: 'desc' },
  });
  return rows.map((gem) =>
    mapGem(gem, { includePendingPhotos: true, roundSensitiveCoordinates: false }),
  );
}

/**
 * A submitter may withdraw a gem while it is still in review. Once an editor
 * has decided, the record stays for the audit trail and the owner must contact
 * support instead.
 */
export async function deleteOwnPendingGem(user: AuthenticatedUser, gemId: bigint) {
  const gem = await prisma.gem.findUnique({
    where: { id: gemId },
    include: {
      photos: {
        select: { storageKey: true, processedKey: true, archivedKey: true },
      },
    },
  });
  // A non-owner gets the same answer as a missing gem so ids cannot be probed.
  if (!gem || gem.submittedBy !== user.id) {
    throw notFound('GEM_NOT_FOUND', 'That hidden gem was not found.');
  }
  if (gem.status !== 'pending') {
    throw conflict(
      'GEM_NOT_DELETABLE',
      'This gem has already been reviewed and can no longer be withdrawn.',
    );
  }

  await deleteGemStorageObjects(
    gem.photos.flatMap((photo) => [photo.storageKey, photo.processedKey, photo.archivedKey]),
  );
  await prisma.$transaction(async (tx) => {
    await tx.gem.delete({ where: { id: gemId } });
    await writeAudit(tx, {
      actorId: user.id,
      action: 'user.gem.withdraw_pending',
      targetType: 'gem',
      targetId: gemId,
      details: { previousStatus: gem.status, photosDeleted: gem.photos.length },
    });
  });
  return { id: gem.id };
}

export function assertCanReview(user: AuthenticatedUser) {
  if (user.role !== 'admin') throw forbidden('FORBIDDEN', 'Only admins can review gems.');
}

export const GEM_BOUNDS = GEM_NEPAL;
