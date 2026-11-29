import type { User } from '@prisma/client';
import { prisma } from '../../db/prisma';
import { badRequest, conflict } from '../../common/errors/AppError';
import { uniqueUsername } from '../../common/utils/username';
import { adminEmails } from '../../config/env';
import type { SyncInput } from './auth.schemas';

export interface FirebaseIdentity {
  uid: string;
  email?: string;
  name?: string;
  /** True for Google/other verified providers; false for unverified password accounts. */
  emailVerified?: boolean;
}

function isBootstrapAdmin(email: string | null | undefined): boolean {
  return Boolean(email && adminEmails.has(email.trim().toLowerCase()));
}

function bootstrapAuditData(user: User) {
  return {
    actorId: null,
    action: 'system.admin.bootstrap',
    targetType: 'user',
    targetId: user.id,
    details: { email: user.email, source: 'ADMIN_EMAILS' },
  };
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
    username: user.username,
    leaderboardOptIn: user.leaderboardOptIn,
    language: user.language,
    totalXp: user.totalXp,
    levelNo: user.levelNo,
    createdAt: user.createdAt,
  };
}

export async function syncUser(identity: FirebaseIdentity, input: SyncInput) {
  let existing = await prisma.user.findUnique({ where: { firebaseUid: identity.uid } });

  if (existing) {
    if (existing.deletedAt) {
      throw conflict(
        'ACCOUNT_DELETED',
        'This account was deleted. Contact support if you need it restored.',
      );
    }

    // Rows created before the username migration get one on their next sign-in.
    if (!existing.username) {
      const id = existing.id;
      const source = existing.email.split('@')[0] || existing.name;
      existing = await prisma.$transaction(async (tx) =>
        tx.user.update({
          where: { id },
          data: { username: await uniqueUsername(tx, source, id) },
        }),
      );
    }

    // A configured bootstrap admin is promoted the first time they sign in,
    // even if the account was created before the email was added.
    if (isBootstrapAdmin(existing.email) && existing.role !== 'admin') {
      const existingId = existing.id;
      const promoted = await prisma.$transaction(async (tx) => {
        const user = await tx.user.update({
          where: { id: existingId },
          data: { role: 'admin' },
        });
        await tx.auditLog.create({ data: bootstrapAuditData(user) });
        return user;
      });
      return { user: publicUser(promoted), created: false };
    }

    return { user: publicUser(existing), created: false };
  }

  const email = identity.email?.trim();
  if (!email) {
    throw badRequest('EMAIL_REQUIRED', 'Your sign-in method did not provide an email address.');
  }

  const emailTaken = await prisma.user.findFirst({
    where: { email: { equals: email, mode: 'insensitive' } },
  });
  if (emailTaken) {
    if (emailTaken.deletedAt) {
      throw conflict(
        'ACCOUNT_DELETED',
        'This account was deleted. Contact support if you need it restored.',
      );
    }

    // Same email, different Firebase provider (for example password -> Google).
    // Only a verified email is allowed to take over the existing row; otherwise
    // anyone could register an unverified password account with someone else's
    // address and steal it.
    if (!identity.emailVerified) {
      throw conflict(
        'EMAIL_IN_USE',
        'An account with this email already exists. Sign in with the original method.',
      );
    }

    const linked = await prisma.$transaction(async (tx) => {
      const updated = await tx.user.update({
        where: { id: emailTaken.id },
        data: {
          firebaseUid: identity.uid,
          ...(emailTaken.username
            ? {}
            : {
                username: await uniqueUsername(
                  tx,
                  emailTaken.email.split('@')[0] || emailTaken.name,
                  emailTaken.id,
                ),
              }),
        },
      });
      await tx.auditLog.create({
        data: {
          actorId: null,
          action: 'system.auth.link',
          targetType: 'user',
          targetId: updated.id,
          details: {
            email: updated.email,
            fromUid: emailTaken.firebaseUid,
            toUid: identity.uid,
            source: 'verified-email',
          },
        },
      });

      if (isBootstrapAdmin(updated.email) && updated.role !== 'admin') {
        const promoted = await tx.user.update({
          where: { id: updated.id },
          data: { role: 'admin' },
        });
        await tx.auditLog.create({ data: bootstrapAuditData(promoted) });
        return promoted;
      }
      return updated;
    });

    return { user: publicUser(linked), created: false };
  }

  const role = isBootstrapAdmin(email) ? 'admin' : 'traveler';

  const user = await prisma.$transaction(async (tx) => {
    const created = await tx.user.create({
      data: {
        firebaseUid: identity.uid,
        email,
        name: input.name?.trim() || identity.name?.trim() || email.split('@')[0] || 'Traveller',
        username: await uniqueUsername(
          tx,
          input.name?.trim() || identity.name?.trim() || email.split('@')[0] || 'Traveller',
        ),
        phone: input.phone ?? null,
        countryCode: input.countryCode,
        role,
        language: input.language ?? 'en',
      },
    });
    if (role === 'admin') {
      await tx.auditLog.create({ data: bootstrapAuditData(created) });
    }
    return created;
  });

  return { user: publicUser(user), created: true };
}
