import type { MutationCtx } from "../_generated/server";
import { XP_VALUES, type XpType, DAILY_XP_CAP } from "./constants";
import { nextId } from "./ids";
import { now, startOfUtcDay } from "./time";

export interface AwardOutcome {
  awarded: boolean;
  capped: boolean;
  points: number;
  totalXp: number;
  levelNo: number;
  levelUp: { levelNo: number; name: string } | null;
  badges: Array<{ code: string; name: string }>;
}

function levelFor(totalXp: number, levels: Array<{ levelNo: number; xpRequired: number }>) {
  let current = 1;
  for (const level of levels) {
    if (totalXp >= level.xpRequired && level.levelNo > current) current = level.levelNo;
  }
  return current;
}

/**
 * Adds one XP row and moves the cached totals. Mirrors
 * server/src/modules/progress/xp.service.ts: unique per (user,type,source),
 * daily cap per UTC day, level recompute, badge grants.
 */
export async function awardXp(
  ctx: MutationCtx,
  input: { userId: number; type: XpType; sourceId: number; points?: number },
): Promise<AwardOutcome> {
  const points = input.points ?? XP_VALUES[input.type];
  const user = await ctx.db
    .query("users")
    .withIndex("by_legacyId", (q) => q.eq("id", input.userId))
    .unique();
  if (!user) {
    return {
      awarded: false,
      capped: false,
      points: 0,
      totalXp: 0,
      levelNo: 1,
      levelUp: null,
      badges: [],
    };
  }

  const existing = await ctx.db
    .query("xpEvents")
    .withIndex("by_user_type_sourceId", (q) =>
      q.eq("userId", input.userId).eq("type", input.type).eq("sourceId", input.sourceId),
    )
    .first();
  if (existing) {
    return {
      awarded: false,
      capped: false,
      points: existing.points,
      totalXp: user.totalXp,
      levelNo: user.levelNo,
      levelUp: null,
      badges: [],
    };
  }

  const today = await ctx.db
    .query("xpEvents")
    .withIndex("by_user_createdAt", (q) =>
      q.eq("userId", input.userId).gte("createdAt", startOfUtcDay()),
    )
    .collect();
  const usedToday = today.reduce((sum, event) => sum + event.points, 0);
  const grant = Math.min(points, Math.max(0, DAILY_XP_CAP - usedToday));
  if (grant <= 0) {
    return {
      awarded: false,
      capped: true,
      points: 0,
      totalXp: user.totalXp,
      levelNo: user.levelNo,
      levelUp: null,
      badges: [],
    };
  }

  await ctx.db.insert("xpEvents", {
    id: await nextId(ctx),
    userId: input.userId,
    type: input.type,
    sourceId: input.sourceId,
    points: grant,
    createdAt: now(),
  });

  const totalXp = user.totalXp + grant;
  const levels = await ctx.db.query("levels").withIndex("by_levelNo").collect();
  levels.sort((a, b) => a.levelNo - b.levelNo);
  const levelNo = levelFor(totalXp, levels as Array<{ levelNo: number; xpRequired: number }>);
  const levelUpRow = levels.find((level) => level.levelNo === levelNo);
  const levelUp =
    levelNo !== user.levelNo && levelUpRow
      ? { levelNo: levelUpRow.levelNo, name: levelUpRow.name }
      : null;

  await ctx.db.patch(user._id, { totalXp, levelNo });

  const badges = await grantBadges(ctx, input.userId);
  return {
    awarded: true,
    capped: grant < points,
    points: grant,
    totalXp,
    levelNo,
    levelUp,
    badges,
  };
}

async function grantBadges(ctx: MutationCtx, userId: number) {
  const visits = await ctx.db
    .query("visits")
    .withIndex("by_user_visitedAt", (q) => q.eq("userId", userId))
    .collect();
  const owned = await ctx.db
    .query("userBadges")
    .withIndex("by_user_earnedAt", (q) => q.eq("userId", userId))
    .collect();
  const checkins = await ctx.db
    .query("xpEvents")
    .withIndex("by_user_createdAt", (q) => q.eq("userId", userId))
    .collect();

  const ownedBadges = [];
  for (const entry of owned) {
    const badge = await ctx.db
      .query("badges")
      .withIndex("by_legacyId", (q) => q.eq("id", entry.badgeId))
      .unique();
    if (badge) ownedBadges.push(badge);
  }
  const ownedCodes = new Set(ownedBadges.map((badge) => badge.code));

  const siteIds = new Set<number>();
  let patanVisits = 0;
  for (const visit of visits) {
    siteIds.add(visit.siteId);
    const site = await ctx.db
      .query("sites")
      .withIndex("by_legacyId", (q) => q.eq("id", visit.siteId))
      .unique();
    if (site?.name.includes("Patan")) patanVisits += 1;
  }

  const indraEvents = await ctx.db.query("events").collect();
  const indraIds = new Set(
    indraEvents.filter((event) => event.name.includes("Indra Jatra")).map((event) => event.id),
  );
  const checkinIds = checkins
    .filter((event) => event.type === "event_checkin")
    .map((event) => event.sourceId);

  const earned: string[] = [];
  if (!ownedCodes.has("valley_explorer") && siteIds.size >= 7) earned.push("valley_explorer");
  if (!ownedCodes.has("patan_circuit") && patanVisits >= 3) earned.push("patan_circuit");
  if (
    !ownedCodes.has("indra_jatra_2026") &&
    checkinIds.some((id) => indraIds.has(id))
  ) {
    earned.push("indra_jatra_2026");
  }
  if (earned.length === 0) return [];

  const allBadges = await ctx.db.query("badges").collect();
  const granted = [];
  for (const code of earned) {
    const badge = allBadges.find((row) => row.code === code);
    if (!badge) continue;
    await ctx.db.insert("userBadges", {
      id: await nextId(ctx),
      userId,
      badgeId: badge.id,
      earnedAt: now(),
    });
    granted.push({ code: badge.code, name: badge.name });
  }
  return granted;
}
