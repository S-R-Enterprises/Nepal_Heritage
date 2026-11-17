import { randomUUID } from 'node:crypto';
import type { User } from '@prisma/client';
import { prisma } from '../../db/prisma';
import { notFound } from '../../common/errors/AppError';
import type { z } from 'zod';
import { publicUser } from '../auth/auth.service';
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
  if (input.leaderboardOptIn !== undefined) data.leaderboardOptIn = input.leaderboardOptIn;

  const user = await prisma.user.update({ where: { id: userId }, data });
  return publicUser(user);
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
