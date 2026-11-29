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

import { prisma } from '../src/db/prisma';
import { awardsGemXp } from '../src/modules/admin/admin.rules';
import {
  assertCaptureTime,
  assertGemPhotoKeys,
  computeGemFlags,
  createIdempotentGem,
  distanceMeters,
} from '../src/modules/gems/gems.service';
import { createGemSchema, resolvedGemFields } from '../src/modules/gems/gems.schemas';

const NOW = new Date('2026-11-19T12:00:00.000Z');
const UUID = '11111111-2222-4333-8444-555555555555';
const KEY = `gems/incoming/7/${UUID}/1-photo.jpg`;

function cameraBody(overrides: Record<string, unknown> = {}) {
  return {
    localUuid: UUID,
    name: 'Rooftop view',
    note: 'A quiet rooftop with a clear view of the valley.',
    category: 'viewpoint',
    lat: 27.6727,
    lng: 85.3253,
    originalLat: 27.6727,
    originalLng: 85.3253,
    accuracyM: 12,
    capturedAt: new Date(NOW.getTime() - 120_000).toISOString(),
    isMocked: false,
    isSacred: false,
    source: 'camera',
    photoKeys: [KEY],
    ...overrides,
  };
}

function mockTx(insertCount = 1, id = 42n, status = 'pending' as const) {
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

beforeEach(() => {
  vi.clearAllMocks();
  vi.mocked(prisma.$transaction).mockReset();
});

describe('createGemSchema', () => {
  it('accepts the camera-first payload and its short field names', () => {
    const parsed = createGemSchema.safeParse(cameraBody());
    expect(parsed.success).toBe(true);
    if (parsed.success) {
      const fields = resolvedGemFields(parsed.data);
      expect(fields.latitude).toBe(27.6727);
      expect(fields.description).toContain('rooftop');
      expect(fields.source).toBe('camera');
    }
  });

  it('still accepts the legacy manual form', () => {
    const parsed = createGemSchema.safeParse({
      name: 'Old temple',
      description: 'A very detailed legacy description that used to be required.',
      category: 'temple',
      latitude: 27.7,
      longitude: 85.3,
      photos: [],
    });
    expect(parsed.success).toBe(true);
    if (parsed.success) expect(resolvedGemFields(parsed.data).source).toBe('manual');
  });

  it('rejects unknown fields, non-Nepal camera pins and bad accuracy', () => {
    expect(createGemSchema.safeParse({ ...cameraBody(), surprise: 1 }).success).toBe(false);
    expect(createGemSchema.safeParse(cameraBody({ lat: 20.0 })).success).toBe(false);
    expect(createGemSchema.safeParse(cameraBody({ accuracyM: 101 })).success).toBe(false);
  });
});

describe('capture evidence helpers', () => {
  it('computes every server-side flag', () => {
    const flags = computeGemFlags(
      {
        latitude: 27.7,
        longitude: 85.3,
        originalLatitude: 27.0,
        originalLongitude: 85.3,
        accuracyM: 45,
        capturedAt: new Date(NOW.getTime() - 4 * 86_400_000),
        isMocked: true,
        isSacred: true,
      },
      NOW,
    );
    expect(flags).toEqual([
      'mocked_location',
      'low_accuracy',
      'moved_pin_far',
      'old_capture',
      'sacred_or_private',
    ]);
  });

  it('leaves a clean 10 m camera fix unflagged', () => {
    expect(
      computeGemFlags(
        {
          latitude: 27.7,
          longitude: 85.3,
          originalLatitude: 27.7,
          originalLongitude: 85.3,
          accuracyM: 10,
          capturedAt: new Date(NOW.getTime() - 60_000),
          isMocked: false,
          isSacred: false,
        },
        NOW,
      ),
    ).toEqual([]);
  });

  it('measures pin movement in metres', () => {
    expect(distanceMeters(27.7, 85.3, 27.7, 85.3)).toBe(0);
    expect(distanceMeters(27.7, 85.3, 27.71, 85.3)).toBeGreaterThan(1000);
  });

  it('rejects impossible times and keys outside the caller prefix', () => {
    expect(() => assertCaptureTime(new Date(NOW.getTime() + 10 * 60_000), NOW)).toThrow();
    expect(() => assertCaptureTime(new Date(NOW.getTime() - 31 * 86_400_000), NOW)).toThrow();
    expect(() => assertCaptureTime(new Date(NOW.getTime() - 60_000), NOW)).not.toThrow();
    expect(() => assertGemPhotoKeys(7n, UUID, [KEY])).not.toThrow();
    expect(() => assertGemPhotoKeys(7n, UUID, ['gems/incoming/8/other/x.jpg'])).toThrow();
  });

  it('blocks XP on flagged gems until the editor clears the flag', () => {
    expect(awardsGemXp('pending', 'approved', ['mocked_location'])).toBe(false);
    expect(awardsGemXp('pending', 'approved', ['mocked_location'], ['mocked_location'])).toBe(true);
    expect(awardsGemXp('pending', 'approved', ['sacred_or_private'])).toBe(true);
    expect(awardsGemXp('approved', 'approved')).toBe(false);
  });
});

describe('createIdempotentGem', () => {
  it('inserts once, stores incoming photo keys and writes a status event', async () => {
    const tx = mockTx(1);
    const parsed = createGemSchema.parse(cameraBody());
    const result = await createIdempotentGem(7n, parsed, UUID, NOW);

    expect(result).toEqual({ id: 42n, status: 'pending', created: true });
    expect(tx.$executeRaw).toHaveBeenCalledTimes(1);
    expect(tx.gemPhoto.createMany).toHaveBeenCalledWith({
      data: [
        expect.objectContaining({
          gemId: 42n,
          storageKey: KEY,
          status: 'incoming',
          url: `private://${KEY}`,
        }),
      ],
    });
    expect(tx.gemStatusEvent.create).toHaveBeenCalledTimes(1);
  });
});
