import { randomUUID } from 'node:crypto';
import { Prisma, type User } from '@prisma/client';
import { prisma } from '../../db/prisma';
import { conflict, notFound } from '../../common/errors/AppError';
import type { z } from 'zod';
import { publicUser } from '../auth/auth.service';
import { socialUser } from '../social/social.service';
import type { deviceTokenSchema, updateMeSchema } from './users.schemas';

type UpdateInput = z.infer<typeof updateMeSchema>;
type DeviceTokenInput = z.infer<typeof deviceTokenSchema>;

export async function getMe(userId: bigint) {
  const user = await prisma.user.findUnique({ where: { id: userId } });
  if (!user) throw notFound('USER_NOT_FOUND', 'Your profile could not be found.');
  return publicUser(user);
}

export async function updateMe(userId: bigint, input: UpdateInput) {
  const data: Record<string, unknown> = {};
  if (input.name !== undefined) data.name = input.name;
  if (input.phone !== undefined) data.phone = input.phone;
  if (input.countryCode !== undefined) data.countryCode = input.countryCode;
  if (input.language !== undefined) data.language = input.language;
  if (input.nickname !== undefined) data.nickname = input.nickname;
  if (input.username !== undefined) data.username = input.username;
  if (input.leaderboardOptIn !== undefined) data.leaderboardOptIn = input.leaderboardOptIn;

  try {
    const user = await prisma.user.update({ where: { id: userId }, data });
    return publicUser(user);
  } catch (error) {
    if (
      input.username !== undefined &&
      error instanceof Prisma.PrismaClientKnownRequestError &&
      error.code === 'P2002'
    ) {
      throw conflict('USERNAME_TAKEN', 'That username is already in use.');
    }
    throw error;
  }
}

/** Finds travellers by the unique username or by their display name. */
export async function searchUsers(viewerId: bigint, query: string) {
  const q = query.trim().toLowerCase();
  const numericId = /^\d+$/.test(q) ? BigInt(q) : null;
  const rows = await prisma.user.findMany({
    where: {
      deletedAt: null,
      id: { not: viewerId },
      OR: [
        ...(numericId !== null ? [{ id: numericId }] : []),
        { username: { contains: q, mode: 'insensitive' } },
        { name: { contains: q, mode: 'insensitive' } },
        { nickname: { contains: q, mode: 'insensitive' } },
      ],
    },
    take: 20,
    orderBy: { username: 'asc' },
  });

  const rank = (user: User) => {
    const username = user.username.toLowerCase();
    const name = user.name.toLowerCase();
    if (username === q) return 0;
    if (username.startsWith(q)) return 1;
    if (name.startsWith(q)) return 2;
    return 3;
  };
  rows.sort((a, b) => rank(a) - rank(b) || a.username.localeCompare(b.username));
  return { users: rows.map(socialUser) };
}

/** Soft-deletes the account and anonymises personal fields. Financial rows are retained. */
export async function deleteMe(userId: bigint) {
  const user = await prisma.user.findUnique({ where: { id: userId } });
  if (!user) throw notFound('USER_NOT_FOUND', 'Your profile could not be found.');

  const suffix = randomUUID();
  await prisma.user.update({
    where: { id: userId },
    data: {
      name: 'Deleted traveller',
      email: `deleted+${userId}@deleted.invalid`,
      firebaseUid: `deleted-${userId}-${suffix}`,
      username: `d_${userId}_${suffix.slice(0, 8)}`,
      phone: null,
      nickname: null,
      leaderboardOptIn: false,
      deletedAt: new Date(),
    },
  });

  await prisma.deviceToken.deleteMany({ where: { userId } });
}

export async function exportMe(userId: bigint) {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    include: {
      bookings: {
        include: {
          items: { include: { ticketType: { include: { site: true } }, tickets: true } },
          payments: true,
        },
      },
      visits: { include: { site: true } },
      xpEvents: true,
      submittedGems: { include: { photos: true } },
      userBadges: { include: { badge: true } },
    },
  });
  if (!user) throw notFound('USER_NOT_FOUND', 'Your profile could not be found.');

  const { firebaseUid: _firebaseUid, ...safe } = user;
  return safe;
}

export async function registerDeviceToken(userId: bigint, input: DeviceTokenInput) {
  const token = await prisma.deviceToken.upsert({
    where: { fcmToken: input.fcmToken },
    create: { userId, fcmToken: input.fcmToken, platform: input.platform },
    update: { userId, platform: input.platform },
  });
  return { id: token.id, platform: token.platform, createdAt: token.createdAt };
}

export type { User };
