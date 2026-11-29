import type { NextFunction, Request, Response } from 'express';
import { beforeEach, describe, expect, it, vi } from 'vitest';

vi.mock('../src/db/prisma', () => ({
  prisma: {
    $transaction: vi.fn(),
  },
}));

vi.mock('../src/modules/uploads/uploads.service', () => ({
  checkGemPhoto: vi.fn(),
  isStorageConfigured: vi.fn(() => false),
  publicUrlFor: vi.fn((key: string) => key),
  privatePhotoUrlFor: vi.fn((key: string) => `private://${key}`),
  makeGemUploadSlots: vi.fn(),
}));

import { AppError } from '../src/common/errors/AppError';
import { prisma } from '../src/db/prisma';
import { submitGem } from '../src/modules/gems/gems.controller';
import { createGemSchema } from '../src/modules/gems/gems.schemas';

const UUID = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';
const KEY = `gems/incoming/7/${UUID}/1-photo.jpg`;
const BODY = createGemSchema.parse({
  localUuid: UUID,
  name: 'Valley lookout',
  note: 'A long enough optional note about this quiet valley lookout.',
  category: 'viewpoint',
  lat: 27.67,
  lng: 85.32,
  originalLat: 27.67,
  originalLng: 85.32,
  accuracyM: 9,
  capturedAt: new Date(Date.now() - 60_000).toISOString(),
  isMocked: false,
  isSacred: false,
  source: 'camera',
  photoKeys: [KEY],
});

function mockTx(insertCount: number, id: bigint, status: string) {
  const tx = {
    $executeRaw: vi.fn().mockResolvedValue(insertCount),
    $queryRaw: vi.fn().mockResolvedValue([{ id, status }]),
    gemPhoto: { createMany: vi.fn().mockResolvedValue({ count: 1 }) },
    gemStatusEvent: { create: vi.fn().mockResolvedValue({}) },
  };
  vi.mocked(prisma.$transaction).mockImplementation(async (callback: never) =>
    (callback as (client: typeof tx) => unknown)(tx),
  );
  return tx;
}

function fakeReq(idempotencyKey: string | undefined): Request {
  return {
    user: { id: 7n, role: 'traveler' },
    body: BODY,
    header: (name: string) => (name === 'Idempotency-Key' ? idempotencyKey : undefined),
  } as unknown as Request;
}

async function invoke(idempotencyKey: string | undefined) {
  const res = {
    statusCode: 200,
    body: undefined as unknown,
    status(code: number) {
      this.statusCode = code;
      return this;
    },
    json(body: unknown) {
      this.body = body;
      return this;
    },
  } as unknown as Response & { statusCode: number; body: unknown };
  let nextError: unknown;
  const next = ((error?: unknown) => {
    nextError = error;
  }) as NextFunction;

  submitGem(fakeReq(idempotencyKey), res, next);
  await new Promise<void>((resolve) => setImmediate(resolve));
  return { res, nextError };
}

beforeEach(() => {
  vi.clearAllMocks();
  vi.mocked(prisma.$transaction).mockReset();
});

describe('POST /gems idempotency', () => {
  it('returns 201 with the new id on the first send', async () => {
    mockTx(1, 99n, 'pending');
    const { res, nextError } = await invoke(UUID);

    expect(nextError).toBeUndefined();
    expect(res.statusCode).toBe(201);
    expect((res.body as { data: { id: bigint } }).data.id).toBe(99n);
    expect((res.body as { id: bigint }).id).toBe(99n);
  });

  it('returns 409 with the same id on a replay and never inserts photos again', async () => {
    const firstTx = mockTx(1, 99n, 'pending');
    const first = await invoke(UUID);
    expect(first.res.statusCode).toBe(201);

    // A replay (double tap, connectivity retry or Workmanager rerun) hits the
    // unique index; DO NOTHING returns 0 rows affected.
    const replayTx = mockTx(0, 99n, 'approved');
    const replay = await invoke(UUID);

    expect(replay.nextError).toBeUndefined();
    expect(replay.res.statusCode).toBe(409);
    expect((replay.res.body as { data: { id: bigint; status: string } }).data).toEqual({
      id: 99n,
      status: 'approved',
    });
    expect((replay.res.body as { id: bigint }).id).toBe(99n);
    expect(firstTx.gemPhoto.createMany).toHaveBeenCalledTimes(1);
    expect(replayTx.gemPhoto.createMany).not.toHaveBeenCalled();
    expect(replayTx.gemStatusEvent.create).not.toHaveBeenCalled();
  });

  it('rejects a mismatched Idempotency-Key before touching the database', async () => {
    const { nextError } = await invoke('wrong-key');
    expect(nextError).toBeInstanceOf(AppError);
    expect((nextError as AppError).status).toBe(400);
    expect((nextError as AppError).code).toBe('IDEMPOTENCY_MISMATCH');
    expect(prisma.$transaction).not.toHaveBeenCalled();
  });
});
