import { prisma } from '../db/prisma';

/**
 * Promotes an existing user row to admin by email.
 *
 * Usage:
 *   npm run admin:promote -- rohan0maske@gmail.com
 *
 * The user must have signed in once so /auth/sync has created their row.
 * For a fresh account, setting ADMIN_EMAILS is enough: the first sign-in
 * creates or promotes the account automatically.
 */
async function main() {
  const email = process.argv[2]?.trim().toLowerCase();
  if (!email) {
    console.error('Usage: npm run admin:promote -- <email>');
    process.exitCode = 1;
    return;
  }

  const user = await prisma.user.findUnique({ where: { email } });
  if (!user) {
    console.error(
      `No user with email ${email}. Sign in with that account once, then run this again.`,
    );
    process.exitCode = 1;
    return;
  }

  if (user.deletedAt) {
    console.error(`User ${email} is deleted. Restore the account before promoting it.`);
    process.exitCode = 1;
    return;
  }

  if (user.role === 'admin') {
    console.log(`${email} is already an admin.`);
    return;
  }

  await prisma.$transaction(async (tx) => {
    const updated = await tx.user.update({
      where: { id: user.id },
      data: { role: 'admin' },
    });
    await tx.auditLog.create({
      data: {
        actorId: null,
        action: 'system.admin.promote',
        targetType: 'user',
        targetId: updated.id,
        details: { email: updated.email, from: user.role, to: 'admin', source: 'cli' },
      },
    });
  });

  console.log(`${email} is now an admin.`);
}

main()
  .catch((error) => {
    console.error('Failed to promote the user:', error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
