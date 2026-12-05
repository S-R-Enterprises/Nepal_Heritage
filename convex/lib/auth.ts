import type { MutationCtx, QueryCtx } from "../_generated/server";
import type { UserDoc } from "./documents";
import { forbidden, unauthorized } from "./errors";

export type DbCtx = QueryCtx | MutationCtx;

export async function userByUid(ctx: DbCtx, uid: string | null): Promise<UserDoc | null> {
  if (!uid) return null;
  return await ctx.db
    .query("users")
    .withIndex("by_firebaseUid", (q) => q.eq("firebaseUid", uid))
    .unique();
}

export async function userById(ctx: DbCtx, id: number): Promise<UserDoc | null> {
  return await ctx.db
    .query("users")
    .withIndex("by_legacyId", (q) => q.eq("id", id))
    .unique();
}

export function requireUser(user: UserDoc | null): UserDoc {
  if (!user) throw unauthorized("UNAUTHENTICATED", "Sign in to continue.");
  if (user.deletedAt) throw unauthorized("ACCOUNT_DELETED", "This account was deleted.");
  return user;
}

const RANK: Record<string, number> = { traveler: 1, operator: 2, admin: 3 };

/** Admins are always allowed where an operator is required (same as Express). */
export function requireRole(user: UserDoc | null, ...roles: Array<"traveler" | "operator" | "admin">) {
  const current = requireUser(user);
  const required = Math.min(...roles.map((role) => RANK[role]));
  if (RANK[current.role] < required) {
    throw forbidden("FORBIDDEN", "You do not have permission to do that.");
  }
  return current;
}

export function isAdmin(user: UserDoc | null): boolean {
  return user?.role === "admin";
}

export async function operatorOwnsSite(ctx: DbCtx, userId: number, siteId: number) {
  return await ctx.db
    .query("operatorSites")
    .withIndex("by_user_site", (q) => q.eq("userId", userId).eq("siteId", siteId))
    .unique();
}
