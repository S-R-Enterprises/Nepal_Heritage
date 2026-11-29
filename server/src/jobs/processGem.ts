import { createHash, randomUUID } from 'node:crypto';
import {
  CopyObjectCommand,
  DeleteObjectCommand,
  GetObjectCommand,
  HeadObjectCommand,
  PutObjectCommand,
} from '@aws-sdk/client-s3';
import sharp from 'sharp';
import { env } from '../config/env';
import { logger } from '../common/utils/logger';
import { prisma } from '../db/prisma';
import {
  GEM_PHOTO_CONTENT_TYPE,
  MAX_GEM_PHOTO_BYTES,
  getStorageClient,
  isStorageConfigured,
  publicUrlFor,
} from '../modules/uploads/uploads.service';

export const PROCESSED_GEM_MAX_DIMENSION = 1600;
const PROCESSED_GEM_QUALITY = 82;

export interface ProcessedGemPhoto {
  bytes: Buffer;
  width: number;
  height: number;
  sha256: string;
}

/**
 * Decode, auto-orient and re-encode an incoming photo. Sharp drops EXIF and
 * other metadata by default, so location/device details never reach the public
 * copy even if a client uploaded them.
 */
export async function buildProcessedGemPhoto(input: Buffer): Promise<ProcessedGemPhoto> {
  const processed = await sharp(input, { failOn: 'error', limitInputPixels: 50_000_000 })
    .rotate()
    .resize(PROCESSED_GEM_MAX_DIMENSION, PROCESSED_GEM_MAX_DIMENSION, {
      fit: 'inside',
      withoutEnlargement: true,
    })
    .jpeg({ quality: PROCESSED_GEM_QUALITY, mozjpeg: true })
    .toBuffer({ resolveWithObject: true });

  if (!processed.info.width || !processed.info.height) {
    throw new Error('photo_not_decodable');
  }

  return {
    bytes: processed.data,
    width: processed.info.width,
    height: processed.info.height,
    sha256: createHash('sha256').update(processed.data).digest('hex'),
  };
}

/**
 * Move the private original out of gems/incoming/ after the clean copy is
 * ready. A failure here is logged but never blocks the submission: the file
 * remains in a private prefix either way.
 */
async function archiveIncomingOriginal(
  photoId: bigint,
  gemId: bigint,
  incomingKey: string,
): Promise<void> {
  try {
    const client = getStorageClient();
    const bucket = env.STORAGE_BUCKET!;
    const archiveKey = `gems/archive/${gemId.toString()}/${photoId.toString()}-${randomUUID()}.jpg`;
    await client.send(
      new CopyObjectCommand({
        Bucket: bucket,
        CopySource: `${bucket}/${incomingKey}`,
        Key: archiveKey,
        MetadataDirective: 'COPY',
      }),
    );
    await client.send(new DeleteObjectCommand({ Bucket: bucket, Key: incomingKey }));
    await prisma.gemPhoto.update({
      where: { id: photoId },
      data: { archivedKey: archiveKey, archivedAt: new Date() },
    });
  } catch (error) {
    logger.warn(
      { err: error, photoId: photoId.toString(), gemId: gemId.toString() },
      'Could not archive incoming gem photo',
    );
  }
}

/** Best-effort reverse geocoding; provider failures must not block processing. */
export async function fillGemLocationNames(
  gemId: bigint,
  latitude: number,
  longitude: number,
): Promise<void> {
  const template = env.GEM_GEOCODE_URL_TEMPLATE;
  if (!template) return;
  try {
    const gem = await prisma.gem.findUnique({
      where: { id: gemId },
      select: { municipality: true, addressText: true },
    });
    if (!gem || (gem.municipality && gem.addressText)) return;

    const url = template
      .replace('{lat}', encodeURIComponent(latitude.toString()))
      .replace('{lon}', encodeURIComponent(longitude.toString()));
    const response = await fetch(url, {
      headers: {
        Accept: 'application/json',
        'User-Agent': env.GEM_GEOCODE_USER_AGENT,
      },
      signal: AbortSignal.timeout(4_000),
    });
    if (!response.ok) return;
    const payload = (await response.json()) as {
      display_name?: unknown;
      address?: Record<string, unknown>;
    };
    const address = payload.address ?? {};
    const municipality = [
      address.municipality,
      address.city,
      address.town,
      address.village,
      address.county,
    ].find((value): value is string => typeof value === 'string' && value.trim().length > 0);
    const addressText =
      typeof payload.display_name === 'string' ? payload.display_name.slice(0, 300) : null;

    if (!municipality && !addressText) return;
    await prisma.gem.update({
      where: { id: gemId },
      data: {
        ...(municipality ? { municipality: municipality.slice(0, 120) } : {}),
        ...(addressText ? { addressText } : {}),
      },
    });
  } catch (error) {
    logger.warn(
      { err: error, gemId: gemId.toString() },
      'Reverse geocoding unavailable; leaving place names empty',
    );
  }
}

/** Adds near_duplicate/duplicate_of once, using the SQL radius function. */
async function markNearDuplicate(gemId: bigint): Promise<void> {
  const gem = await prisma.gem.findUnique({
    where: { id: gemId },
    select: { latitude: true, longitude: true, flags: true, duplicateOf: true },
  });
  if (!gem || gem.flags.includes('near_duplicate')) return;

  try {
    const rows = await prisma.$queryRaw<Array<{ gem_id: bigint; distance_m: number }>>`
      SELECT gem_id, distance_m
      FROM gems_within_radius(
        ${Number(gem.latitude)}::double precision,
        ${Number(gem.longitude)}::double precision,
        50::double precision,
        ${gemId}::bigint
      )`;
    const nearest = rows[0];
    if (!nearest) return;
    await prisma.gem.update({
      where: { id: gemId },
      data: {
        flags: { push: 'near_duplicate' },
        ...(gem.duplicateOf === null ? { duplicateOf: nearest.gem_id } : {}),
      },
    });
    logger.info(
      { gemId: gemId.toString(), metres: Math.round(nearest.distance_m) },
      'Gem flagged as a near duplicate',
    );
  } catch (error) {
    // The SQL function is added by the migration; an old database must not
    // block photo processing.
    logger.warn({ err: error, gemId: gemId.toString() }, 'Duplicate lookup unavailable');
  }
}

async function processOne(photo: {
  id: bigint;
  gemId: bigint;
  storageKey: string | null;
}): Promise<'ready' | 'rejected'> {
  const key = photo.storageKey!;
  const client = getStorageClient();
  const bucket = env.STORAGE_BUCKET!;

  const head = await client.send(new HeadObjectCommand({ Bucket: bucket, Key: key }));
  if (head.ContentType !== GEM_PHOTO_CONTENT_TYPE || (head.ContentLength ?? 0) === 0) {
    throw new Error('photo_wrong_type');
  }
  if ((head.ContentLength ?? 0) > MAX_GEM_PHOTO_BYTES) {
    throw new Error('photo_too_large');
  }

  const object = await client.send(new GetObjectCommand({ Bucket: bucket, Key: key }));
  if (!object.Body) throw new Error('photo_missing');
  const bytes = Buffer.from(await object.Body.transformToByteArray());
  const processed = await buildProcessedGemPhoto(bytes);

  // Publish only the cleaned copy under gems/processed/. The original is moved
  // to a private archive and deleted after the retention window.
  const processedKey = `gems/processed/${photo.gemId.toString()}/${randomUUID()}.jpg`;
  await client.send(
    new PutObjectCommand({
      Bucket: bucket,
      Key: processedKey,
      Body: processed.bytes,
      ContentType: GEM_PHOTO_CONTENT_TYPE,
    }),
  );
  await prisma.gemPhoto.update({
    where: { id: photo.id },
    data: {
      status: 'ready',
      width: processed.width,
      height: processed.height,
      bytes: processed.bytes.length,
      sha256: processed.sha256,
      processedKey,
      url: publicUrlFor(processedKey),
    },
  });

  await archiveIncomingOriginal(photo.id, photo.gemId, key);
  const gem = await prisma.gem.findUnique({
    where: { id: photo.gemId },
    select: { latitude: true, longitude: true },
  });
  if (gem) {
    await fillGemLocationNames(
      photo.gemId,
      Number(gem.latitude),
      Number(gem.longitude),
    );
  }

  const remaining = await prisma.gemPhoto.count({
    where: { gemId: photo.gemId, status: 'incoming' },
  });
  if (remaining === 0) await markNearDuplicate(photo.gemId);
  return 'ready';
}

/**
 * DB-driven job: every restart picks up photos still marked 'incoming', so no
 * external queue (pg-boss/Redis) is required.
 */
export async function processIncomingGemPhotos(batchSize = 10): Promise<number> {
  if (!isStorageConfigured()) return 0;

  const pending = await prisma.gemPhoto.findMany({
    where: { status: 'incoming', storageKey: { not: null } },
    orderBy: { createdAt: 'asc' },
    take: batchSize,
    select: { id: true, gemId: true, storageKey: true },
  });

  let ready = 0;
  for (const photo of pending) {
    try {
      await processOne(photo);
      ready += 1;
    } catch (error) {
      logger.warn(
        { err: error, photoId: photo.id.toString(), gemId: photo.gemId.toString() },
        'Gem photo processing failed',
      );
      const reason = error instanceof Error ? error.message : 'processing_failed';
      if (reason === 'photo_wrong_type' || reason === 'photo_too_large' || reason === 'photo_not_decodable') {
        await prisma.gemPhoto.update({ where: { id: photo.id }, data: { status: 'rejected' } });
      }
      // Network errors stay 'incoming' and are retried on the next tick.
    }
  }
  return ready;
}

/** Deletes archived originals once the private retention window has passed. */
export async function deleteExpiredGemArchives(now = new Date()): Promise<number> {
  if (!isStorageConfigured()) return 0;
  const cutoff = new Date(
    now.getTime() - env.GEM_ARCHIVE_RETENTION_DAYS * 24 * 60 * 60_000,
  );
  const expired = await prisma.gemPhoto.findMany({
    where: { archivedKey: { not: null }, archivedAt: { lt: cutoff } },
    select: { id: true, archivedKey: true },
  });
  if (expired.length === 0) return 0;

  const client = getStorageClient();
  let deleted = 0;
  for (const photo of expired) {
    if (!photo.archivedKey) continue;
    try {
      await client.send(
        new DeleteObjectCommand({
          Bucket: env.STORAGE_BUCKET,
          Key: photo.archivedKey,
        }),
      );
      await prisma.gemPhoto.update({
        where: { id: photo.id },
        data: { archivedKey: null, archivedAt: null },
      });
      deleted += 1;
    } catch (error) {
      logger.warn(
        { err: error, photoId: photo.id.toString() },
        'Could not delete an expired gem archive',
      );
    }
  }
  return deleted;
}
