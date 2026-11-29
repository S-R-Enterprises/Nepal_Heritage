import { beforeEach, describe, expect, it, vi } from 'vitest';

const { storageSend } = vi.hoisted(() => ({ storageSend: vi.fn() }));

vi.mock('../src/db/prisma', () => ({
  prisma: {
    gem: { findMany: vi.fn(), deleteMany: vi.fn() },
    gemPhoto: { findMany: vi.fn(), update: vi.fn() },
    user: { findUnique: vi.fn(), update: vi.fn() },
    deviceToken: { deleteMany: vi.fn() },
  },
}));

vi.mock('../src/modules/uploads/uploads.service', () => ({
  GEM_PHOTO_CONTENT_TYPE: 'image/jpeg',
  MAX_GEM_PHOTO_BYTES: 6 * 1024 * 1024,
  checkGemPhoto: vi.fn(),
  deleteGemStorageObjects: vi.fn(),
  getStorageClient: vi.fn(() => ({ send: storageSend })),
  isStorageConfigured: vi.fn(() => true),
  makeGemUploadSlots: vi.fn(),
  privatePhotoUrlFor: vi.fn((key: string) => `private://${key}`),
  publicUrlFor: vi.fn((key: string) => `https://cdn.example/${key}`),
  signedReadUrlFor: vi.fn(async (key: string) => `https://signed.example/${key}`),
}));

vi.mock('../src/modules/progress/xp.service', () => ({ awardXp: vi.fn() }));
vi.mock('../src/jobs/reconcile.job', () => ({ reconciliationReport: vi.fn() }));
vi.mock('../src/modules/payments/gateways', () => ({
  gatewayAdapter: {},
  isMockPayments: () => true,
}));
vi.mock('../src/modules/auth/auth.service', () => ({ publicUser: vi.fn((user) => user) }));

import { safeLogPath } from '../src/common/utils/logger';
import { prisma } from '../src/db/prisma';
import { deleteExpiredGemArchives } from '../src/jobs/processGem';
import { mapAdminGem } from '../src/modules/admin/admin.service';
import { deleteGemStorageObjects } from '../src/modules/uploads/uploads.service';
import { deleteMe } from '../src/modules/users/users.service';

beforeEach(() => {
  vi.clearAllMocks();
  storageSend.mockResolvedValue({});
});

describe('safeLogPath', () => {
  it('drops coordinate queries and replaces gem ids', () => {
    expect(
      safeLogPath('/api/v1/gems/42?lat=27.7172&lng=85.324&photoKey=gems/incoming/x.jpg'),
    ).toBe('/api/v1/gems/:id?gemId=42');
    expect(safeLogPath('/api/v1/gems?near=27.7,85.3')).toBe('/api/v1/gems');
    expect(safeLogPath()).toBe('');
  });
});

describe('mapAdminGem', () => {
  it('gives editors a signed URL for an incoming original, not a public one', async () => {
    const gem = {
      id: 3n,
      name: 'Ridge viewpoint',
      description: 'Quiet place',
      category: 'viewpoint',
      latitude: 27.7172,
      longitude: 85.324,
      status: 'pending',
      reviewNote: null,
      reviewedAt: null,
      createdAt: new Date('2026-11-29T00:00:00Z'),
      publishedAt: null,
      isSacred: false,
      flags: [],
      source: 'camera',
      accuracyM: 12,
      capturedAt: new Date('2026-11-29T00:00:00Z'),
      receivedAt: new Date('2026-11-29T00:01:00Z'),
      isMocked: false,
      originalLatitude: 27.7172,
      originalLongitude: 85.324,
      clientUuid: '11111111-2222-4333-8444-555555555555',
      submitter: { id: 9n, name: 'Sita', nickname: null, email: 'sita@example.com' },
      photos: [
        {
          id: 1n,
          url: 'private://gems/incoming/9/u/1.jpg',
          storageKey: 'gems/incoming/9/u/1.jpg',
          processedKey: null,
          status: 'incoming',
        },
        {
          id: 2n,
          url: 'https://cdn.example/gems/processed/3/clean.jpg',
          storageKey: 'gems/incoming/9/u/2.jpg',
          processedKey: 'gems/processed/3/clean.jpg',
          status: 'ready',
        },
      ],
    };

    const mapped = await mapAdminGem(gem as never);

    expect(mapped.photos[0]?.url).toBe('https://signed.example/gems/incoming/9/u/1.jpg');
    expect(mapped.photos[1]?.url).toBe('https://cdn.example/gems/processed/3/clean.jpg');
  });
});

describe('deleteExpiredGemArchives', () => {
  it('removes only expired originals and clears their archive columns', async () => {
    vi.mocked(prisma.gemPhoto.findMany).mockResolvedValue([
      { id: 7n, archivedKey: 'gems/archive/3/7-old.jpg' },
    ] as never);

    await expect(deleteExpiredGemArchives()).resolves.toBe(1);

    expect(storageSend).toHaveBeenCalledTimes(1);
    expect(prisma.gemPhoto.update).toHaveBeenCalledWith({
      where: { id: 7n },
      data: { archivedKey: null, archivedAt: null },
    });
  });

  it('does nothing when nothing has expired', async () => {
    vi.mocked(prisma.gemPhoto.findMany).mockResolvedValue([] as never);
    await expect(deleteExpiredGemArchives()).resolves.toBe(0);
    expect(storageSend).not.toHaveBeenCalled();
  });
});

describe('deleteMe', () => {
  it('deletes submitted gems and their private, processed and archived objects', async () => {
    vi.mocked(prisma.user.findUnique).mockResolvedValue({ id: 9n } as never);
    vi.mocked(prisma.gem.findMany).mockResolvedValue([
      {
        id: 3n,
        photos: [
          {
            storageKey: 'gems/incoming/9/u/1.jpg',
            processedKey: 'gems/processed/3/clean.jpg',
            archivedKey: 'gems/archive/3/1.jpg',
          },
        ],
      },
    ] as never);
    vi.mocked(prisma.user.update).mockResolvedValue({} as never);
    vi.mocked(prisma.deviceToken.deleteMany).mockResolvedValue({ count: 0 });

    await deleteMe(9n);

    expect(deleteGemStorageObjects).toHaveBeenCalledWith([
      'gems/incoming/9/u/1.jpg',
      'gems/processed/3/clean.jpg',
      'gems/archive/3/1.jpg',
    ]);
    expect(prisma.gem.deleteMany).toHaveBeenCalledWith({ where: { submittedBy: 9n } });
    expect(prisma.deviceToken.deleteMany).toHaveBeenCalledWith({ where: { userId: 9n } });
  });
});
