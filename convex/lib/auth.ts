import type { Doc } from "../_generated/dataModel";
import type { MutationCtx, QueryCtx } from "../_generated/server";
import { fail, type ApiResult } from "./api";

export type Ctx = QueryCtx | MutationCtx;
export type AppUser = Doc<"users">;

const RANK = { traveler: 1, operator: 2, admin: 3 } as const;

export async function findUserByUid(
  ctx: Ctx,
  uid: string,
): Promise<AppUser | null> {
  return await ctx.db
    .query("users")
    .withIndex("by_firebase_uid", (q) => q.eq("firebaseUid", uid))
    .unique();
}

export async function requireUser(
  ctx: Ctx,
  uid: string | null,
): Promise<{ user: AppUser } | { error: ApiResult }> {
  if (!uid) {
    return { error: fail(401, "UNAUTHENTICATED", "Sign in to continue.") };
  }
  const user = await findUserByUid(ctx, uid);
  if (!user) {
    return {
      error: fail(401, "USER_NOT_SYNCED", "Finish signing in to continue."),
    };
  }
  if (user.deletedAt) {
    return { error: fail(401, "ACCOUNT_DELETED", "This account was deleted.") };
  }
  return { user };
}

export function roleAtLeast(user: AppUser, role: AppUser["role"]): boolean {
  return RANK[user.role] >= RANK[role];
}

export async function requireRole(
  ctx: Ctx,
  uid: string | null,
  role: AppUser["role"],
): Promise<{ user: AppUser } | { error: ApiResult }> {
  const auth = await requireUser(ctx, uid);
  if ("error" in auth) return auth;
  if (!roleAtLeast(auth.user, role)) {
    return {
      error: fail(403, "FORBIDDEN", "You do not have permission to do that."),
    };
  }
  return auth;
}

export function displayName(user: {
  nickname?: string | null;
  name: string;
}): string {
  return user.nickname?.trim() || user.name;
}

export function publicUser(user: AppUser) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    phone: user.phone ?? null,
    countryCode: user.countryCode,
    role: user.role,
    nickname: user.nickname ?? null,
    leaderboardOptIn: user.leaderboardOptIn,
    language: user.language,
    totalXp: user.totalXp,
    levelNo: user.levelNo,
    createdAt: iso(user.createdAt),
  };
}

export function iso(ms: number | null | undefined): string | null {
  if (ms == null) return null;
  return new Date(ms).toISOString();
}
