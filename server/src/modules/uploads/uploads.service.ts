import { randomUUID } from 'node:crypto';
import path from 'node:path';
import { PutObjectCommand, S3Client } from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { env } from '../../config/env';
import { serviceUnavailable } from '../../common/errors/AppError';
import type { z } from 'zod';
import type { uploadSchema } from './uploads.schemas';

type UploadInput = z.infer<typeof uploadSchema>;

function storageConfigured(): boolean {
  return Boolean(
    env.STORAGE_ENDPOINT &&
      env.STORAGE_BUCKET &&
      env.STORAGE_ACCESS_KEY &&
      env.STORAGE_SECRET_KEY,
  );
}

function extensionFor(contentType: string, fileName: string): string {
  const fromName = path.extname(fileName).toLowerCase();
  if (['.jpg', '.jpeg', '.png', '.webp'].includes(fromName)) return fromName;
  if (contentType === 'image/png') return '.png';
  if (contentType === 'image/webp') return '.webp';
  return '.jpg';
}

function publicUrlFor(key: string): string {
  if (env.STORAGE_PUBLIC_BASE_URL) {
    return `${env.STORAGE_PUBLIC_BASE_URL.replace(/\/$/, '')}/${key}`;
  }
  return `${env.STORAGE_ENDPOINT!.replace(/\/$/, '')}/${env.STORAGE_BUCKET}/${key}`;
}

export async function createUploadUrl(userId: bigint, input: UploadInput) {
  if (!storageConfigured()) {
    throw serviceUnavailable(
      'STORAGE_NOT_CONFIGURED',
      'Photo uploads are not configured on this server yet.',
    );
  }

  const client = new S3Client({
    region: env.STORAGE_REGION,
    endpoint: env.STORAGE_ENDPOINT,
    forcePathStyle: true,
    credentials: {
      accessKeyId: env.STORAGE_ACCESS_KEY!,
      secretAccessKey: env.STORAGE_SECRET_KEY!,
    },
  });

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
