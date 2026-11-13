import type { User } from '@prisma/client';
import { prisma } from '../../db/prisma';
import { badRequest, conflict } from '../../common/errors/AppError';
import type { SyncInput } from './auth.schemas';

export interface FirebaseIdentity {
  uid: string;
  email?: string;
  name?: string;
}

export function publicUser(user: User) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    phone: user.phone,
    countryCode: user.countryCode,
    role: user.role,
    nickname: user.nickname,
    leaderboardOptIn: user.leaderboardOptIn,
    language: user.language,
    totalXp: user.totalXp,
    levelNo: user.levelNo,
    createdAt: user.createdAt,
  };
}

export async function syncUser(identity: FirebaseIdentity, input: SyncInput) {
  const existing = await prisma.user.findUnique({ where: { firebaseUid: identity.uid } });

  if (existing) {
    if (existing.deletedAt) {
      throw conflict(
        'ACCOUNT_DELETED',
        'This account was deleted. Contact support if you need it restored.',
      );
    }
    return { user: publicUser(existing), created: false };
  }

  const email = identity.email?.trim();
  if (!email) {
    throw badRequest('EMAIL_REQUIRED', 'Your sign-in method did not provide an email address.');
  }

  const emailTaken = await prisma.user.findUnique({ where: { email } });
  if (emailTaken) {
    throw conflict(
      'EMAIL_IN_USE',
      'An account with this email already exists. Sign in with the original method.',
    );
  }

  const user = await prisma.user.create({
    data: {
      firebaseUid: identity.uid,
      email,
      name: input.name?.trim() || identity.name?.trim() || email.split('@')[0] || 'Traveller',
      phone: input.phone ?? null,
      countryCode: input.countryCode,
      role: 'traveler',
      language: input.language ?? 'en',
    },
  });

  return { user: publicUser(user), created: true };
}
