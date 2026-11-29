import { beforeEach, describe, expect, it, vi } from 'vitest';

vi.mock('../src/db/prisma', () => ({
  prisma: {
    gem: { findUnique: vi.fn(), delete: vi.fn() },
    $transaction: vi.fn(),
  },
}));

vi.mock('../src/modules/uploads/uploads.service', () => ({
  deleteGemStorageObjects: vi.fn(),
  checkGemPhoto: vi.fn(),
  isStorageConfigured: vi.fn(() => false),
  privatePhotoUrlFor: vi.fn((key: string) => `private://${key}`),
  signedReadUrlFor: vi.fn(),
  publicUrlFor: vi.fn((key: string) => key),
  makeGemUploadSlots: vi.fn(),
}));

import type { AuthenticatedUser } from '../src/common/types/auth';
import { prisma } from '../src/db/prisma';
import { deleteOwnPendingGem } from '../src/modules/gems/gems.service';
import { deleteGemStorageObjects } from '../src/modules/uploads/uploads.service';

const owner = { id: 7n, role: 'traveler' } as AuthenticatedUser;

function gem(status = 'pending', submittedBy = 7n) {
  return {
    id: 12n,
    submittedBy,
    status,
    photos: [
      {
        storageKey: 'gems/incoming/7/uuid/1-photo.jpg',
        processedKey: 'gems/processed/12/clean.jpg',
        archivedKey: null,
      },
    ],
  };
}

function mockTransaction() {
  const tx = {
    gem: { delete: vi.fn().mockResolvedValue({}) },
    auditLog: { create: vi.fn().mockResolvedValue({}) },
  };
  vi.mocked(prisma.$transaction).mockImplementation(
    async (callback: never) => (callback as (client: typeof tx) => unknown)(tx),
  );
  return tx;
}

beforeEach(() => {
  vi.clearAllMocks();
  vi.mocked(prisma.gem.findUnique).mockResolvedValue(gem() as never);
  mockTransaction();
});

describe('deleteOwnPendingGem', () => {
  it('deletes storage objects, the row and an audit event', async () => {
    const tx = mockTransaction();
    await expect(deleteOwnPendingGem(owner, 12n)).resolves.toEqual({ id: 12n });

    expect(deleteGemStorageObjects).toHaveBeenCalledWith([
      'gems/incoming/7/uuid/1-photo.jpg',
      'gems/processed/12/clean.jpg',
      null,
    ]);
    expect(tx.gem.delete).toHaveBeenCalledWith({ where: { id: 12n } });
    expect(tx.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          action: 'user.gem.withdraw_pending',
          targetId: 12n,
        }),
      }),
    );
  });

  it('does not let another user withdraw a gem', async () => {
    vi.mocked(prisma.gem.findUnique).mockResolvedValue(gem('pending', 8n) as never);
    await expect(deleteOwnPendingGem(owner, 12n)).rejects.toMatchObject({
      status: 404,
      code: 'GEM_NOT_FOUND',
    });
    expect(deleteGemStorageObjects).not.toHaveBeenCalled();
  });

  it('keeps gems that an editor has already decided on', async () => {
    vi.mocked(prisma.gem.findUnique).mockResolvedValue(gem('approved') as never);
    await expect(deleteOwnPendingGem(owner, 12n)).rejects.toMatchObject({
      status: 409,
      code: 'GEM_NOT_DELETABLE',
    });
    expect(prisma.$transaction).not.toHaveBeenCalled();
  });
});
