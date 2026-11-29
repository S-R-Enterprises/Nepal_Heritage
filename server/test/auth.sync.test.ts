import { beforeEach, describe, expect, it, vi } from 'vitest';

const mocks = vi.hoisted(() => {
  const tx = {
    user: { update: vi.fn(), create: vi.fn(), findUnique: vi.fn() },
    auditLog: { create: vi.fn() },
  };
  return {
    tx,
    prisma: {
      user: { findUnique: vi.fn(), findFirst: vi.fn(), create: vi.fn() },
      auditLog: { create: vi.fn() },
      $transaction: vi.fn(async (fn: (tx: typeof tx) => unknown) => fn(tx)),
    },
  };
});

vi.mock('../src/db/prisma', () => ({ prisma: mocks.prisma }));
vi.mock('../src/config/env', () => ({
  adminEmails: new Set(['rohan0maske@gmail.com']),
}));

import { syncUser } from '../src/modules/auth/auth.service';

const existing = {
  id: 1n,
  firebaseUid: 'old-uid',
  email: 'rohan0maske@gmail.com',
  name: 'Rohan',
  phone: null,
  countryCode: 'NP',
  role: 'traveler' as const,
  nickname: null,
  username: 'rohan',
  leaderboardOptIn: false,
  language: 'en' as const,
  totalXp: 0,
  levelNo: 1,
  deletedAt: null,
  createdAt: new Date(),
};

describe('syncUser sign-in method linking', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    mocks.prisma.user.findUnique.mockResolvedValue(null);
    mocks.prisma.user.findFirst.mockResolvedValue(null);
    mocks.tx.user.findUnique.mockResolvedValue(null);
    mocks.prisma.$transaction.mockImplementation(async (fn) => fn(mocks.tx));
  });

  it('links a verified email to the existing row and re-applies the bootstrap admin role', async () => {
    mocks.prisma.user.findFirst.mockResolvedValue(existing);
    mocks.tx.user.update
      .mockResolvedValueOnce({ ...existing, firebaseUid: 'new-uid' })
      .mockResolvedValueOnce({ ...existing, firebaseUid: 'new-uid', role: 'admin' });

    const result = await syncUser(
      { uid: 'new-uid', email: 'rohan0maske@gmail.com', emailVerified: true },
      { countryCode: 'NP' },
    );

    expect(result.created).toBe(false);
    expect(result.user.role).toBe('admin');
    expect(mocks.tx.user.update).toHaveBeenCalledTimes(2);
    expect(mocks.tx.auditLog.create).toHaveBeenCalledTimes(2);
    expect(mocks.tx.auditLog.create.mock.calls[0]?.[0]?.data?.action).toBe('system.auth.link');
    expect(mocks.tx.auditLog.create.mock.calls[1]?.[0]?.data?.action).toBe(
      'system.admin.bootstrap',
    );
  });

  it('keeps rejecting an unverified email that belongs to another sign-in method', async () => {
    mocks.prisma.user.findFirst.mockResolvedValue(existing);

    await expect(
      syncUser(
        { uid: 'new-uid', email: 'rohan0maske@gmail.com', emailVerified: false },
        { countryCode: 'NP' },
      ),
    ).rejects.toMatchObject({ code: 'EMAIL_IN_USE', status: 409 });
    expect(mocks.prisma.$transaction).not.toHaveBeenCalled();
  });

  it('gives a new traveller a unique username derived from their name', async () => {
    mocks.tx.user.create.mockResolvedValue({ ...existing, username: 'sita_sharma' });

    const result = await syncUser(
      {
        uid: 'new-uid',
        email: 'sita@example.com',
        name: 'Sita Sharma',
        emailVerified: true,
      },
      { countryCode: 'NP', name: 'Sita Sharma' },
    );

    expect(result.created).toBe(true);
    expect(mocks.tx.user.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ username: 'sita_sharma' }),
      }),
    );
  });
});
