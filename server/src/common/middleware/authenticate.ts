import {
  firebaseAuth,
  hasFirebaseAdminCredentials,
  isFirebaseConfigured,
} from '../../config/firebase';
import { prisma } from '../../db/prisma';
import { serviceUnavailable, unauthorized } from '../errors/AppError';
import { asyncHandler } from '../utils/asyncHandler';

function bearerToken(header: string | undefined): string | null {
  if (!header) return null;
  const [scheme, token] = header.split(' ');
  if (!scheme || scheme.toLowerCase() !== 'bearer' || !token) return null;
  return token;
}

async function verify(header: string | undefined) {
  const token = bearerToken(header);
  if (!token) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  if (!isFirebaseConfigured) {
    throw serviceUnavailable(
      'FIREBASE_NOT_CONFIGURED',
      'Sign-in is not configured on this server yet.',
    );
  }

  try {
    // Revocation checks require an Admin credential. Without one (local dev
    // with only FIREBASE_PROJECT_ID) we still verify the token signature and
    // claims against Google's public keys.
    return await firebaseAuth.verifyIdToken(token, hasFirebaseAdminCredentials);
  } catch {
    throw unauthorized('INVALID_TOKEN', 'Your session is invalid or has expired.');
  }
}

/** Verifies the Firebase ID token without requiring a synced user row. */
export const verifyFirebaseToken = asyncHandler(async (req, _res, next) => {
  const decoded = await verify(req.headers.authorization);
  req.firebase = {
    uid: decoded.uid,
    email: decoded.email,
    name: decoded.name,
    picture: decoded.picture,
    emailVerified: decoded.email_verified,
  };
  next();
});

/** Verifies the token and loads the matching, non-deleted user row. */
export const authenticate = asyncHandler(async (req, _res, next) => {
  const decoded = await verify(req.headers.authorization);
  req.firebase = {
    uid: decoded.uid,
    email: decoded.email,
    name: decoded.name,
    picture: decoded.picture,
    emailVerified: decoded.email_verified,
  };

  const user = await prisma.user.findUnique({ where: { firebaseUid: decoded.uid } });

  if (!user || user.deletedAt) {
    throw unauthorized('USER_NOT_SYNCED', 'Complete sign-in by calling /auth/sync.');
  }

  req.user = {
    id: user.id,
    firebaseUid: user.firebaseUid,
    name: user.name,
    email: user.email,
    role: user.role,
    countryCode: user.countryCode,
    language: user.language,
    nickname: user.nickname,
    leaderboardOptIn: user.leaderboardOptIn,
    totalXp: user.totalXp,
    levelNo: user.levelNo,
  };

  next();
});
