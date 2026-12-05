import type { UserDoc } from "./documents";
import { iso } from "./time";

export interface PublicUser {
  id: number;
  name: string;
  email: string;
  phone: string | null;
  countryCode: string;
  role: string;
  nickname: string | null;
  leaderboardOptIn: boolean;
  language: string;
  totalXp: number;
  levelNo: number;
  createdAt: string;
}

/** Same shape as auth.service.ts `publicUser`, with Dates serialised to ISO. */
export function publicUser(user: UserDoc): PublicUser {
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
    createdAt: iso(user.createdAt) as string,
  };
}

/** Deliberately small: a friend does not need another traveller's email/phone. */
export function socialUser(user: UserDoc) {
  return {
    id: user.id,
    name: user.name,
    displayName: user.nickname || user.name,
    nickname: user.nickname,
    countryCode: user.countryCode,
    totalXp: user.totalXp,
    levelNo: user.levelNo,
  };
}

export function userRef(user: UserDoc) {
  return { id: user.id, name: user.name, nickname: user.nickname };
}
