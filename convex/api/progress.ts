import { internalQuery } from "../_generated/server";
import { apiArgs } from "../lib/args";
import { isRecord, ok, raw, readString } from "../lib/api";
import { displayName, requireUser, type Ctx } from "../lib/auth";
import { startOfUtcMonth } from "../lib/time";
import { iso } from "../lib/time";
import type { Doc } from "../_generated/dataModel";

async function progressFor(ctx: Ctx, user: Doc<"users">) {
  const levels = await ctx.db.query("levels").collect();
  levels.sort((a, b) => a.levelNo - b.levelNo);
  const current =
    levels.find((level) => level.levelNo === user.levelNo) ??
    levels[0] ??
    null;
  const next = levels.find((level) => level.levelNo > user.levelNo) ?? null;

  const visits = await ctx.db
    .query("visits")
    .withIndex("by_user", (q) => q.eq("userId", user.id))
    .collect();
  const xpEvents = await ctx.db
    .query("xpEvents")
    .withIndex("by_user_created", (q) => q.eq("userId", user.id))
    .collect();
  const userBadges = await ctx.db
    .query("userBadges")
    .withIndex("by_user", (q) => q.eq("userId", user.id))
    .collect();
  const allBadges = await ctx.db.query("badges").collect();
  const siteIds = [...new Set(visits.map((visit) => visit.siteId))];

  const stamps = [];
  for (const siteId of siteIds) {
    const site = await ctx.db
      .query("sites")
      .withIndex("by_numeric_id", (q) => q.eq("id", siteId))
      .unique();
    if (!site) continue;
    const latest = visits
      .filter((visit) => visit.siteId === siteId)
      .sort((a, b) => b.visitedAt - a.visitedAt)[0];
    stamps.push({
      siteId,
      name: site.name,
      nameNe: site.nameNe ?? null,
      visitedAt: iso(latest.visitedAt),
    });
  }
  stamps.sort(
    (a, b) => Date.parse(b.visitedAt ?? "") - Date.parse(a.visitedAt ?? ""),
  );

  const badges = userBadges
    .map((userBadge) => {
      const badge = allBadges.find((row) => row.id === userBadge.badgeId);
      return badge
        ? {
            code: badge.code,
            name: badge.name,
            description: badge.description,
            earnedAt: iso(userBadge.earnedAt),
          }
        : null;
    })
    .filter((badge): badge is NonNullable<typeof badge> => Boolean(badge));

  const recentXp = [...xpEvents]
    .sort((a, b) => b.createdAt - a.createdAt)
    .slice(0, 10)
    .map((event) => ({
      id: event.id,
      type: event.type,
      points: event.points,
      createdAt: iso(event.createdAt),
    }));

  const xpIntoLevel = current ? user.totalXp - current.xpRequired : 0;
  const xpForNext = next && current
    ? Math.max(1, next.xpRequired - current.xpRequired)
    : next
      ? Math.max(1, next.xpRequired)
      : null;

  return {
    user: {
      id: user.id,
      name: user.name,
      nickname: user.nickname ?? null,
      totalXp: user.totalXp,
      levelNo: user.levelNo,
      leaderboardOptIn: user.leaderboardOptIn,
    },
    level: {
      levelNo: current?.levelNo ?? 1,
      name: current?.name ?? "Traveller",
      xpRequired: current?.xpRequired ?? 0,
      next: next
        ? { levelNo: next.levelNo, name: next.name, xpRequired: next.xpRequired }
        : null,
      xpIntoLevel,
      xpForNext,
    },
    levels: levels.map((level) => ({
      levelNo: level.levelNo,
      name: level.name,
      xpRequired: level.xpRequired,
      achieved: level.xpRequired <= user.totalXp,
      current: level.levelNo === user.levelNo,
    })),
    stats: {
      siteVisits: visits.length,
      sitesVisited: siteIds.length,
      eventCheckins: xpEvents.filter((event) => event.type === "event_checkin")
        .length,
      treksCompleted: xpEvents.filter((event) => event.type === "trek_complete")
        .length,
      badges: badges.length,
    },
    stamps,
    badges,
    recentXp,
  };
}

export const progress = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    return ok(await progressFor(ctx, auth.user));
  },
});

export async function leaderboardFor(
  ctx: Ctx,
  viewer: Doc<"users">,
  periodRaw: string | undefined,
) {
  const period =
    periodRaw === "month" || periodRaw === "season" ? periodRaw : "all";
  const scope = "global";

  const allUsers = await ctx.db.query("users").collect();
  const optedIn = allUsers.filter(
    (user) => user.leaderboardOptIn && !user.deletedAt,
  );

  const scores = new Map<number, number>();
  if (period === "all") {
    for (const user of optedIn) scores.set(user.id, user.totalXp);
  } else {
    const since =
      period === "month" ? startOfUtcMonth() : Date.now() - 90 * 86_400_000;
    const events = await ctx.db.query("xpEvents").collect();
    for (const event of events) {
      if (event.createdAt < since) continue;
      scores.set(event.userId, (scores.get(event.userId) ?? 0) + event.points);
    }
  }

  const ranked = optedIn
    .map((user) => ({
      user,
      totalXp: scores.get(user.id) ?? 0,
    }))
    .sort((a, b) =>
      b.totalXp !== a.totalXp
        ? b.totalXp - a.totalXp
        : a.user.createdAt - b.user.createdAt,
    )
    .slice(0, 50)
    .map((row, index) => ({
      rank: index + 1,
      userId: row.user.id,
      name: displayName(row.user),
      totalXp: row.totalXp,
      levelNo: row.user.levelNo,
      isMe: row.user.id === viewer.id,
    }));

  const mine = ranked.find((row) => row.isMe);
  const myWindowXp =
    period === "all" ? viewer.totalXp : scores.get(viewer.id) ?? 0;

  return {
    period,
    scope,
    data: ranked,
    me: {
      rank: mine?.rank ?? null,
      totalXp: viewer.leaderboardOptIn ? myWindowXp : viewer.totalXp,
      optedIn: viewer.leaderboardOptIn,
    },
  };
}

export const leaderboard = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    return raw(
      await leaderboardFor(ctx, auth.user, readString(query.period)),
    );
  },
});

export const levels = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const rows = await ctx.db.query("levels").collect();
    rows.sort((a, b) => a.levelNo - b.levelNo);
    return ok(
      rows.map((level) => ({
        levelNo: level.levelNo,
        name: level.name,
        xpRequired: level.xpRequired,
        createdAt: iso(level.createdAt),
      })),
    );
  },
});

export { progressFor };
