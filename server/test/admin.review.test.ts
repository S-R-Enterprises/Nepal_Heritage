import { beforeEach, describe, expect, it, vi } from 'vitest';

vi.mock('../src/db/prisma', () => ({
  prisma: {
    gem: { findUnique: vi.fn(), findMany: vi.fn(), count: vi.fn(), update: vi.fn() },
    gemPhoto: { findMany: vi.fn() },
    gemStatusEvent: { create: vi.fn() },
    auditLog: { create: vi.fn() },
    $transaction: vi.fn(),
  },
}));

vi.mock('../src/modules/progress/xp.service', () => ({
  awardXp: vi.fn(async () => ({
    awarded: true,
    capped: false,
    points: 25,
    totalXp: 25,
    levelNo: 1,
    levelUp: null,
    badges: [],
  })),
}));

vi.mock('../src/jobs/reconcile.job', () => ({
  reconciliationReport: vi.fn(),
}));
vi.mock('../src/modules/payments/gateways', () => ({
  gatewayAdapter: {},
  isMockPayments: () => true,
}));

import type { AuthenticatedUser } from '../src/common/types/auth';
import { prisma } from '../src/db/prisma';
import { reviewGem, listGemQueue } from '../src/modules/admin/admin.service';
import { reviewGemSchema } from '../src/modules/admin/admin.schemas';
import { awardXp } from '../src/modules/progress/xp.service';

const admin = {
  id: 1n,
  role: 'admin',
  name: 'Editor',
  email: 'editor@example.com',
} as AuthenticatedUser;

const ORIGINAL_LAT = 27.7172;
const ORIGINAL_LNG = 85.324;

function existingGem(overrides: Record<string, unknown> = {}) {
  return {
    id: 5n,
    submittedBy: 9n,
    clientUuid: '11111111-2222-4333-8444-555555555555',
    // A fresh camera submission has no editor-filled details yet.
    name: null,
    description: null,
    category: null,
    latitude: ORIGINAL_LAT,
    longitude: ORIGINAL_LNG,
    originalLatitude: ORIGINAL_LAT,
    originalLongitude: ORIGINAL_LNG,
    accuracyM: 12,
    capturedAt: new Date('2026-11-19T11:00:00.000Z'),
    receivedAt: new Date('2026-11-19T12:00:00.000Z'),
    createdAt: new Date('2026-11-19T12:00:00.000Z'),
    updatedAt: new Date('2026-11-19T12:00:00.000Z'),
    publishedAt: null,
    isMocked: false,
    isSacred: false,
    source: 'camera',
    flags: [] as string[],
    status: 'pending',
    reviewNote: null,
    reviewedBy: null,
    reviewedAt: null,
    duplicateOf: null,
    municipality: null,
    addressText: null,
    ...overrides,
  };
}

function updatedGem(overrides: Record<string, unknown> = {}) {
  return {
    ...existingGem(),
    photos: [],
    submitter: { id: 9n, name: 'Sita', nickname: null, email: 'sita@example.com' },
    ...overrides,
  };
}

function mockTransaction(row = updatedGem()) {
  const tx = {
    gem: {
      update: vi.fn().mockImplementation((args: { data: Record<string, unknown> }) =>
        Promise.resolve({ ...row, ...args.data }),
      ),
    },
    gemStatusEvent: { create: vi.fn().mockResolvedValue({}) },
    auditLog: { create: vi.fn().mockResolvedValue({}) },
  };
  vi.mocked(prisma.$transaction).mockImplementation(
    async (callback: never) => (callback as (client: typeof tx) => unknown)(tx),
  );
  return tx;
}

beforeEach(() => {
  vi.clearAllMocks();
  vi.mocked(prisma.gem.findUnique).mockResolvedValue(existingGem() as never);
  vi.mocked(prisma.gemPhoto.findMany).mockResolvedValue([
    { status: 'ready', storageKey: 'gems/processed/5/clean.jpg' },
  ] as never);
  mockTransaction();
});

describe('reviewGem photo gating', () => {
  it('refuses approval while a camera photo is still incoming', async () => {
    vi.mocked(prisma.gemPhoto.findMany).mockResolvedValue([
      { status: 'incoming', storageKey: 'gems/incoming/7/uuid/1-photo.jpg' },
    ] as never);

    await expect(
      reviewGem(admin, 5n, {
        decision: 'approved',
        name: 'Hillside shrine',
        category: 'temple',
      }),
    ).rejects.toMatchObject({ status: 409, code: 'PHOTOS_NOT_READY' });
    expect(prisma.$transaction).not.toHaveBeenCalled();
  });

  it('lets an editor inspect an unprocessed photo without publishing', async () => {
    vi.mocked(prisma.gemPhoto.findMany).mockResolvedValue([
      { status: 'incoming', storageKey: 'gems/incoming/7/uuid/1-photo.jpg' },
    ] as never);

    const result = await reviewGem(admin, 5n, {
      decision: 'needs_changes',
      reviewNote: 'The photo is still processing; please wait.',
    });
    expect(result.gem.status).toBe('needs_changes');
    expect(prisma.$transaction).toHaveBeenCalled();
  });

  it('requires a name and category before publishing', async () => {
    await expect(
      reviewGem(admin, 5n, { decision: 'approved' }),
    ).rejects.toMatchObject({ status: 400, code: 'GEM_DETAILS_REQUIRED' });
  });
});

describe('reviewGem editor edits', () => {
  it('saves editor details, a moved pin, and the sacred/private flag', async () => {
    const tx = mockTransaction();

    const result = await reviewGem(admin, 5n, {
      decision: 'approved',
      name: 'Rooftop viewpoint',
      description: 'A quiet rooftop above the valley.',
      category: 'viewpoint',
      latitude: 27.8,
      longitude: 85.5,
      isSacred: true,
      reviewNote: 'Checked the photo against the map.',
    });

    const data = tx.gem.update.mock.calls[0][0].data;
    expect(data.name).toBe('Rooftop viewpoint');
    expect(data.description).toBe('A quiet rooftop above the valley.');
    expect(data.category).toBe('viewpoint');
    expect(data.latitude).toBe(27.8);
    expect(data.longitude).toBe(85.5);
    expect(data.isSacred).toBe(true);
    expect(result.flags).toContain('moved_pin_far');
    expect(result.flags).toContain('sacred_or_private');
    expect(tx.gemStatusEvent.create).toHaveBeenCalledWith({
      data: expect.objectContaining({
        gemId: 5n,
        fromStatus: 'pending',
        toStatus: 'approved',
        actorId: 1n,
        reason: 'Checked the photo against the map.',
      }),
    });
    expect(tx.auditLog.create).toHaveBeenCalled();
  });

  it('does not add moved_pin_far for a small pin adjustment', async () => {
    const result = await reviewGem(admin, 5n, {
      decision: 'approved',
      name: 'Hillside shrine',
      category: 'temple',
      latitude: ORIGINAL_LAT + 0.0005,
      longitude: ORIGINAL_LNG,
    });
    expect(result.flags).not.toContain('moved_pin_far');
  });
});

describe('reviewGem XP rules', () => {
  it('withholds XP while mocked_location remains', async () => {
    vi.mocked(prisma.gem.findUnique).mockResolvedValue(
      existingGem({ flags: ['mocked_location'] }) as never,
    );

    const result = await reviewGem(admin, 5n, {
      decision: 'approved',
      name: 'Hillside shrine',
      category: 'temple',
    });
    expect(result.xp).toBeNull();
    expect(result.xpSuppressed).toBe(true);
    expect(awardXp).not.toHaveBeenCalled();
  });

  it('pays XP once an editor clears the fraud flag', async () => {
    vi.mocked(prisma.gem.findUnique).mockResolvedValue(
      existingGem({ flags: ['mocked_location'] }) as never,
    );

    const result = await reviewGem(admin, 5n, {
      decision: 'approved',
      name: 'Hillside shrine',
      category: 'temple',
      clearFlags: ['mocked_location'],
    });
    expect(result.xp?.points).toBe(25);
    expect(result.xpSuppressed).toBe(false);
    expect(awardXp).toHaveBeenCalledTimes(1);
    expect(result.flags).not.toContain('mocked_location');
  });
});

describe('reviewGem schema', () => {
  it('requires a reason for rejection or changes', () => {
    expect(reviewGemSchema.safeParse({ decision: 'rejected' }).success).toBe(false);
    expect(
      reviewGemSchema.safeParse({ decision: 'needs_changes', reviewNote: '   ' }).success,
    ).toBe(false);
    expect(
      reviewGemSchema.safeParse({ decision: 'rejected', reviewNote: 'Photo shows a face' })
        .success,
    ).toBe(true);
  });
});

describe('listGemQueue', () => {
  it('puts sacred or private gems ahead of older ordinary ones', async () => {
    vi.mocked(prisma.gem.findMany).mockResolvedValue([
      updatedGem({ id: 8n, flags: [] as string[], receivedAt: new Date('2026-11-19T09:00:00Z') }),
      updatedGem({
        id: 9n,
        flags: ['sacred_or_private'],
        receivedAt: new Date('2026-11-19T13:00:00Z'),
      }),
    ] as never);
    vi.mocked(prisma.gem.count).mockResolvedValue(2);

    const page = await listGemQueue(
      { status: 'pending' },
      { page: 1, pageSize: 20, skip: 0, take: 20 },
    );
    expect(page.data.map((item) => item.id)).toEqual([9n, 8n]);
    expect(page.total).toBe(2);
  });
});
