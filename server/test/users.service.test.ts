import { Prisma } from '@prisma/client';
import { beforeEach, describe, expect, it, vi } from 'vitest';

vi.mock('../src/db/prisma', () => ({
  prisma: {
    user: { findMany: vi.fn(), update: vi.fn() },
  },
}));

vi.mock('../src/modules/auth/auth.service', () => ({
  publicUser: (user: { id: bigint; username: string }) => ({
    id: user.id,
    username: user.username,
  }),
}));

vi.mock('../src/modules/social/social.service', () => ({
  socialUser: (user: {
    id: bigint;
    name: string;
    nickname: string | null;
    username: string;
    totalXp: number;
    levelNo: number;
  }) => ({
    id: Number(user.id),
    name: user.name,
    displayName: user.nickname || user.name,
    username: user.username,
    totalXp: user.totalXp,
    levelNo: user.levelNo,
  }),
}));

import { prisma } from '../src/db/prisma';
import { searchUsers, updateMe } from '../src/modules/users/users.service';

function user(id: number, username: string, name = 'Traveller') {
  return {
    id: BigInt(id),
    name,
    nickname: null,
    username,
    totalXp: 0,
    levelNo: 1,
  };
}

describe('user search', () => {
  beforeEach(() => vi.clearAllMocks());

  it('searches by numeric user id as well as by username and name', async () => {
    vi.mocked(prisma.user.findMany).mockResolvedValue([user(9, 'asha')] as never);

    await searchUsers(2n, '9');

    expect(prisma.user.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          OR: expect.arrayContaining([{ id: 9n }]),
        }),
      }),
    );
  });

  it('ranks an exact username first and returns public traveller fields', async () => {
    vi.mocked(prisma.user.findMany).mockResolvedValue([
      user(11, 'asha_two'),
      user(9, 'asha', 'Asha'),
    ] as never);

    const result = await searchUsers(2n, 'asha');

    expect(result.users.map((entry) => entry.id)).toEqual([9, 11]);
    expect(result.users[0]).toMatchObject({ username: 'asha', displayName: 'Asha' });
    expect(result.users[0]).not.toHaveProperty('email');
  });
});

describe('username updates', () => {
  beforeEach(() => vi.clearAllMocks());

  it('reports a duplicate username as a conflict', async () => {
    vi.mocked(prisma.user.update).mockRejectedValue(
      new Prisma.PrismaClientKnownRequestError('unique constraint failed', {
        code: 'P2002',
        clientVersion: 'test',
      }),
    );

    await expect(updateMe(2n, { username: 'asha' })).rejects.toMatchObject({
      status: 409,
      code: 'USERNAME_TAKEN',
    });
  });

  it('saves a valid username change', async () => {
    vi.mocked(prisma.user.update).mockResolvedValue(user(2, 'new_handle') as never);

    const result = await updateMe(2n, { username: 'new_handle' });

    expect(prisma.user.update).toHaveBeenCalledWith({
      where: { id: 2n },
      data: { username: 'new_handle' },
    });
    expect(result).toMatchObject({ username: 'new_handle' });
  });
});
