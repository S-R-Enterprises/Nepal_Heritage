import { Prisma, type UserRole } from '@prisma/client';

export interface AuthenticatedUser {
  id: bigint;
  firebaseUid: string;
  name: string;
  email: string;
  role: UserRole;
  countryCode: string;
  language: 'en' | 'ne';
  nickname: string | null;
  leaderboardOptIn: boolean;
  totalXp: number;
  levelNo: number;
}

declare global {
  namespace Express {
    interface Request {
      user?: AuthenticatedUser;
      firebase?: {
        uid: string;
        email?: string;
        name?: string;
        picture?: string;
        emailVerified?: boolean;
      };
      /** Raw request body, available on webhook routes for signature checks. */
      rawBody?: Buffer;
      /** Deduplication key read from the Idempotency-Key header. */
      idempotencyKey?: string;
    }
  }
}

export function makeJsonSafe() {
  // Prisma returns BIGINT ids as BigInt and DECIMAL as Decimal. Both JSON.stringify
  // badly (throws / emits strings). Convert them to numbers exactly once here.
  (BigInt.prototype as unknown as { toJSON: () => number }).toJSON = function toJSON(this: bigint) {
    return Number(this);
  };
  (Prisma.Decimal.prototype as unknown as { toJSON: () => number }).toJSON = function toJSON(
    this: Prisma.Decimal,
  ) {
    return Number(this);
  };
}
