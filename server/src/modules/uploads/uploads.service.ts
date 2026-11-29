import { randomUUID } from 'node:crypto';
import path from 'node:path';
import {
  DeleteObjectCommand,
  GetObjectCommand,
  HeadObjectCommand,
  PutObjectCommand,
  S3Client,
} from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { env } from '../../config/env';
import { serviceUnavailable } from '../../common/errors/AppError';
import type { z } from 'zod';
import type { GemUploadsInput } from '../gems/gems.schemas';
import type { uploadSchema as LegacyUploadSchema } from './uploads.schemas';

type UploadInput = z.infer<typeof LegacyUploadSchema>;

export const GEM_PHOTO_CONTENT_TYPE = 'image/jpeg';
export const GEM_PHOTO_TTL_SECONDS = 900;
export const MAX_GEM_PHOTO_BYTES = env.GEM_PHOTO_MAX_BYTES;

let cachedClient: S3Client | null = null;

export function isStorageConfigured(): boolean {
  return Boolean(
    env.STORAGE_ENDPOINT && env.STORAGE_BUCKET && env.STORAGE_ACCESS_KEY && env.STORAGE_SECRET_KEY,
  );
}

/** One client for signed URLs, HeadObject and the processing job. */
export function getStorageClient(): S3Client {
  if (!isStorageConfigured()) {
    throw serviceUnavailable(
      'STORAGE_NOT_CONFIGURED',
      'Photo uploads are not configured on this server yet.',
    );
  }
  cachedClient ??= new S3Client({
    region: env.STORAGE_REGION,
    endpoint: env.STORAGE_ENDPOINT,
    forcePathStyle: true,
    credentials: {
      accessKeyId: env.STORAGE_ACCESS_KEY!,
      secretAccessKey: env.STORAGE_SECRET_KEY!,
    },
  });
  return cachedClient;
}

function extensionFor(contentType: string, fileName: string): string {
  const fromName = path.extname(fileName).toLowerCase();
  if (['.jpg', '.jpeg', '.png', '.webp'].includes(fromName)) return fromName;
  if (contentType === 'image/png') return '.png';
  if (contentType === 'image/webp') return '.webp';
  return '.jpg';
}

export function publicUrlFor(key: string): string {
  if (env.STORAGE_PUBLIC_BASE_URL) {
    return `${env.STORAGE_PUBLIC_BASE_URL.replace(/\/$/, '')}/${key}`;
  }
  // Local/dev without storage: keep a stable, harmless value in the NOT NULL
  // url column until a processed (public) copy exists.
  if (!env.STORAGE_ENDPOINT || !env.STORAGE_BUCKET) return key;
  return `${env.STORAGE_ENDPOINT.replace(/\/$/, '')}/${env.STORAGE_BUCKET}/${key}`;
}

/**
 * A deliberately non-fetchable marker for an unprocessed camera photo. It is
 * safe to store in the NOT NULL url column: nobody can turn it into a public
 * URL, and privileged responses replace it with a short-lived signed URL.
 */
export function privatePhotoUrlFor(key: string): string {
  return `private://${key}`;
}

/** Short-lived signed GET for an editor/owner to inspect a private original. */
export async function signedReadUrlFor(
  key: string,
  expiresIn = GEM_PHOTO_TTL_SECONDS,
): Promise<string> {
  if (!isStorageConfigured()) return privatePhotoUrlFor(key);
  const client = getStorageClient();
  return getSignedUrl(
    client,
    new GetObjectCommand({ Bucket: env.STORAGE_BUCKET, Key: key }),
    { expiresIn },
  );
}

/** Removes private originals, processed copies and archived originals together. */
export async function deleteGemStorageObjects(
  keys: Array<string | null | undefined>,
): Promise<void> {
  if (!isStorageConfigured()) return;
  const client = getStorageClient();
  for (const key of keys) {
    if (!key) continue;
    try {
      await client.send(new DeleteObjectCommand({ Bucket: env.STORAGE_BUCKET, Key: key }));
    } catch (error) {
      const status = (error as { $metadata?: { httpStatusCode?: number } }).$metadata
        ?.httpStatusCode;
      const name = (error as { name?: string }).name;
      if (status === 404 || name === 'NotFound' || name === 'NoSuchKey') continue;
      throw error;
    }
  }
}

export async function createUploadUrl(userId: bigint, input: UploadInput) {
  const client = getStorageClient();

  const key = `gems/${userId.toString()}/${randomUUID()}${extensionFor(input.contentType, input.fileName)}`;
  const command = new PutObjectCommand({
    Bucket: env.STORAGE_BUCKET,
    Key: key,
    ContentType: input.contentType,
  });

  const uploadUrl = await getSignedUrl(client, command, { expiresIn: 300 });

  return {
    uploadUrl,
    method: 'PUT' as const,
    key,
    publicUrl: publicUrlFor(key),
    expiresIn: 300,
    headers: { 'Content-Type': input.contentType },
  };
}

export interface GemUploadSlot {
  key: string;
  url: string;
  headers: { 'Content-Type': 'image/jpeg' };
  expiresIn: number;
}

/** Private, user-scoped PUT slots. The app PUTs directly to storage. */
export async function makeGemUploadSlots(
  userId: bigint,
  input: GemUploadsInput,
): Promise<GemUploadSlot[]> {
  const client = getStorageClient();
  const prefix = `gems/incoming/${userId.toString()}/${input.localUuid}/`;

  return Promise.all(
    Array.from({ length: input.count }, async (_, index) => {
      const key = `${prefix}${index + 1}-${randomUUID()}.jpg`;
      const url = await getSignedUrl(
        client,
        new PutObjectCommand({
          Bucket: env.STORAGE_BUCKET,
          Key: key,
          ContentType: GEM_PHOTO_CONTENT_TYPE,
        }),
        { expiresIn: GEM_PHOTO_TTL_SECONDS },
      );
      return {
        key,
        url,
        headers: { 'Content-Type': GEM_PHOTO_CONTENT_TYPE } as const,
        expiresIn: GEM_PHOTO_TTL_SECONDS,
      };
    }),
  );
}

export type GemPhotoProblem = 'photo_missing' | 'photo_wrong_type' | 'photo_too_large' | null;

/** Server-side check after the app PUTs a photo (a signed PUT cannot cap size). */
export async function checkGemPhoto(key: string): Promise<GemPhotoProblem> {
  const client = getStorageClient();
  let head;
  try {
    head = await client.send(
      new HeadObjectCommand({ Bucket: env.STORAGE_BUCKET, Key: key }),
    );
  } catch (error) {
    const status = (error as { $metadata?: { httpStatusCode?: number } }).$metadata?.httpStatusCode;
    const name = (error as { name?: string }).name;
    if (status === 404 || name === 'NotFound' || name === 'NoSuchKey') return 'photo_missing';
    throw error;
  }

  const size = head.ContentLength ?? 0;
  if (size === 0) return 'photo_missing';
  if (head.ContentType !== GEM_PHOTO_CONTENT_TYPE) return 'photo_wrong_type';
  if (size > MAX_GEM_PHOTO_BYTES) return 'photo_too_large';
  return null;
}
