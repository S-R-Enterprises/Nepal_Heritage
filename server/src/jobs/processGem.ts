import { createHash, randomUUID } from 'node:crypto';
import { GetObjectCommand, HeadObjectCommand, PutObjectCommand } from '@aws-sdk/client-s3';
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

/**
 * Reads basic JPEG dimensions without a decoder dependency. Returns null for
 * anything that is not a baseline/progressive SOF-tagged JPEG.
 */
export function parseJpegDimensions(bytes: Buffer): { width: number; height: number } | null {
  if (bytes.length < 4 || bytes[0] !== 0xff || bytes[1] !== 0xd8 || bytes[2] !== 0xff) {
    return null;
  }
  let offset = 2;
  while (offset + 9 < bytes.length) {
    if (bytes[offset] !== 0xff) {
      offset += 1;
      continue;
    }
    let marker = bytes[offset + 1];
    while (marker === 0xff) {
      offset += 1;
      marker = bytes[offset + 1];
    }
    if (marker === 0xd8 || marker === 0x01) {
      offset += 2;
      continue;
    }
    if (marker === 0xd9 || marker === 0xda) break;
    if (marker === undefined) return null;
    const length = bytes.readUInt16BE(offset + 2);
    if (length < 2) break;
    const isSof =
      marker >= 0xc0 && marker <= 0xcf && marker !== 0xc4 && marker !== 0xc8 && marker !== 0xcc;
    if (isSof) {
      return { height: bytes.readUInt16BE(offset + 5), width: bytes.readUInt16BE(offset + 7) };
    }
    offset += 2 + length;
  }
  return null;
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
  const dimensions = parseJpegDimensions(bytes);
  if (!dimensions) throw new Error('photo_not_decodable');

  // TODO(sharp): strip EXIF, auto-orient and resize to <= 1600 px. Until that
  // is available, copy the already-re-encoded phone JPEG to a public key and
  // keep the original under gems/incoming/ for the editor audit trail.
  const sha256 = createHash('sha256').update(bytes).digest('hex');
  const processedKey = `gems/processed/${photo.gemId.toString()}/${randomUUID()}.jpg`;
  await client.send(
    new PutObjectCommand({
      Bucket: bucket,
      Key: processedKey,
      Body: bytes,
      ContentType: GEM_PHOTO_CONTENT_TYPE,
    }),
  );
  await prisma.gemPhoto.update({
    where: { id: photo.id },
    data: {
      status: 'ready',
      width: dimensions.width,
      height: dimensions.height,
      bytes: bytes.length,
      sha256,
      processedKey,
      url: publicUrlFor(processedKey),
    },
  });

  // TODO(geocoding): fill gems.municipality / address_text from a provider
  // whose licence permits storage. A failure must never block the submission.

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
      if (
        reason === 'photo_wrong_type' ||
        reason === 'photo_too_large' ||
        reason === 'photo_not_decodable'
      ) {
        await prisma.gemPhoto.update({ where: { id: photo.id }, data: { status: 'rejected' } });
      }
      // Network errors stay 'incoming' and are retried on the next tick.
    }
  }
  return ready;
}
