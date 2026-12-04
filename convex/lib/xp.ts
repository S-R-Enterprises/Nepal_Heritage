import type { Doc } from "../_generated/dataModel";
import type { MutationCtx } from "../_generated/server";
import { DAILY_XP_CAP, XP_VALUES } from "./constants";
import { nextId } from "./ids";
import { startOfUtcDay } from "./time";

export type XpType = Doc<"xpEvents">["type"];

export async function levelFor(
  ctx: MutationCtx,
  totalXp: number,
): Promise<Doc<"levels"> | null> {
  const levels = await ctx.db.query("levels").collect();
  let best: Doc<"levels"> | null = null;
  for (const level of levels) {
    if (level.xpRequired <= totalXp) {
      if (!best || level.levelNo > best.levelNo) best = level;
    }
  }
  return best;
}

export interface AwardOutcome {
  awarded: boolean;
  capped: boolean;
  points: number;
  totalXp: number;
  levelNo: number;
  levelUp: { levelNo: number; name: string } | null;
  badges: Array<{ code: string; name: string }>;
}

async function earnedBadgeCodes(
  ctx: MutationCtx,
  user: Doc<"users">,
  owned: Set<string>,
): Promise<string[]> {
  const visits = await ctx.db
    .query("visits")
    .withIndex("by_user", (q) => q.eq("userId", user.id))
    .collect();
  const siteIds = new Set(visits.map((visit) => visit.siteId));
  let patanVisits = 0;
  for (const siteId of siteIds) {
    const site = await ctx.db
      .query("sites")
      .withIndex("by_numeric_id", (q) => q.eq("id", siteId))
      .unique();
    if (!site) continue;
    const count = visits.filter((visit) => visit.siteId === siteId).length;
    if (site.name.toLowerCase().includes("patan")) patanVisits += count;
  }

  const xpEvents = await ctx.db
    .query("xpEvents")
    .withIndex("by_user_created", (q) => q.eq("userId", user.id))
    .collect();
  const checkinDayIds = xpEvents
    .filter((event) => event.type === "event_checkin")
    .map((event) => event.sourceId);
  const indraEventIds = new Set<number>();
  const events = await ctx.db.query("events").collect();
  for (const event of events) {
    if (event.name.toLowerCase().includes("indra jatra")) {
      indraEventIds.add(event.id);
    }
  }
  let checkedIntoIndra = false;
  for (const dayId of checkinDayIds) {
    const day = await ctx.db
      .query("eventDays")
      .withIndex("by_numeric_id", (q) => q.eq("id", dayId))
      .unique();
    if (day && indraEventIds.has(day.eventId)) checkedIntoIndra = true;
  }

  const codes: string[] = [];
  if (siteIds.size >= 7 && !owned.has("valley_explorer")) {
    codes.push("valley_explorer");
  }
  if (patanVisits >= 3 && !owned.has("patan_circuit")) {
    codes.push("patan_circuit");
  }
  if (checkedIntoIndra && !owned.has("indra_jatra_2026")) {
    codes.push("indra_jatra_2026");
  }
  return codes;
}

export async function awardXp(
  ctx: MutationCtx,
  user: Doc<"users">,
  type: XpType,
  sourceId: number,
  points?: number,
): Promise<AwardOutcome> {
  const basePoints = points ?? XP_VALUES[type] ?? 0;
  const existing = await ctx.db
    .query("xpEvents")
    .withIndex("by_unique", (q) =>
      q.eq("userId", user.id).eq("type", type).eq("sourceId", sourceId),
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

  const todayStart = startOfUtcDay();
  const todays = await ctx.db
    .query("xpEvents")
    .withIndex("by_user_created", (q) =>
      q.eq("userId", user.id).gte("createdAt", todayStart),
    )
    .collect();
  const used = todays.reduce((sum, event) => sum + event.points, 0);
  const grant = Math.min(basePoints, Math.max(0, DAILY_XP_CAP - used));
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
    id: await nextId(ctx, "xpEvents"),
    userId: user.id,
    type,
    sourceId,
    points: grant,
    createdAt: Date.now(),
  });

  const totalXp = user.totalXp + grant;
  const level = await levelFor(ctx, totalXp);
  const nextLevelNo = level?.levelNo ?? 1;
  const levelUp =
    nextLevelNo !== user.levelNo && level
      ? { levelNo: level.levelNo, name: level.name }
      : null;
  await ctx.db.patch(user._id, { totalXp, levelNo: nextLevelNo });

  const ownedBadges = await ctx.db
    .query("userBadges")
    .withIndex("by_user", (q) => q.eq("userId", user.id))
    .collect();
  const allBadges = await ctx.db.query("badges").collect();
  const ownedCodes = new Set(
    ownedBadges
      .map((row) => allBadges.find((badge) => badge.id === row.badgeId)?.code)
      .filter((code): code is string => Boolean(code)),
  );
  const newCodes = await earnedBadgeCodes(ctx, user, ownedCodes);
  const granted: Array<{ code: string; name: string }> = [];
  for (const code of newCodes) {
    const badge = allBadges.find((row) => row.code === code);
    if (!badge) continue;
    await ctx.db.insert("userBadges", {
      userId: user.id,
      badgeId: badge.id,
      earnedAt: Date.now(),
    });
    granted.push({ code: badge.code, name: badge.name });
  }

  return {
    awarded: true,
    capped: grant < basePoints,
    points: grant,
    totalXp,
    levelNo: nextLevelNo,
    levelUp,
    badges: granted,
  };
}
