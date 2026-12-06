import { internalQuery } from "../_generated/server";
import { apiArgs } from "../lib/args";
import { ok } from "../lib/api";
import { requireUser, type Ctx } from "../lib/auth";
import type { Doc } from "../_generated/dataModel";
import { mapEvent } from "./events";
import { gemView } from "./gems";
import { leaderboardFor, progressFor } from "./progress";
import { listSiteSummaries } from "./sites";
import { mapRoute } from "./treks";
import { startOfUtcDay, utcMidnight } from "../lib/time";

async function latestApprovedGems(ctx: Ctx, take: number) {
  const rows = await ctx.db
    .query("gems")
    .withIndex("by_status_created", (q) => q.eq("status", "approved"))
    .collect();
  rows.sort((a, b) => b.createdAt - a.createdAt);
  return await Promise.all(
    rows
      .slice(0, take)
      .map((gem) => gemView(ctx, gem, { includeUnready: false })),
  );
}

async function upcomingFestivals(ctx: Ctx, lang: "en" | "ne", take: number) {
  const today = startOfUtcDay();
  const rows = await ctx.db
    .query("events")
    .withIndex("by_active", (q) => q.eq("active", true))
    .collect();
  // Keep a festival on the home screen while it is still running, not only
  // before it starts. Ongoing festivals come first, then the next ones.
  const upcoming = rows
    .filter((event) => utcMidnight(event.endDate) >= today)
    .sort((a, b) => {
      const aOngoing = utcMidnight(a.startDate) < today;
      const bOngoing = utcMidnight(b.startDate) < today;
      if (aOngoing !== bOngoing) return aOngoing ? -1 : 1;
      return a.startDate - b.startDate;
    })
    .slice(0, take);
  return await Promise.all(
    upcoming.map((event) => mapEvent(ctx, event, lang, false)),
  );
}

async function firstRoutes(ctx: Ctx, lang: "en" | "ne", take: number) {
  const rows = await ctx.db
    .query("routes")
    .withIndex("by_active", (q) => q.eq("active", true))
    .collect();
  rows.sort((a, b) =>
    a.durationDays !== b.durationDays
      ? a.durationDays - b.durationDays
      : a.name.localeCompare(b.name),
  );
  return await Promise.all(
    rows.slice(0, take).map((route) => mapRoute(ctx, route, lang)),
  );
}

export const home = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const user: Doc<"users"> = auth.user;

    const progress = await progressFor(ctx, user);
    const sites = await listSiteSummaries(ctx, user, args.lang, {
      skip: 0,
      take: 6,
    });
    const routes = await firstRoutes(ctx, args.lang, 5);
    const festivals = await upcomingFestivals(ctx, args.lang, 4);
    const gems = await latestApprovedGems(ctx, 4);
    const leaderboard = await leaderboardFor(ctx, user, "all");

    return ok({
      user: {
        id: user.id,
        name: user.name,
        nickname: user.nickname ?? null,
        countryCode: user.countryCode,
      },
      progress: {
        totalXp: progress.user.totalXp,
        levelNo: progress.level.levelNo,
        levelName: progress.level.name,
        xpIntoLevel: progress.level.xpIntoLevel,
        xpForNext: progress.level.xpForNext,
        nextLevel: progress.level.next,
        sitesVisited: progress.stats.sitesVisited,
        badges: progress.stats.badges,
      },
      upcomingEvent: festivals[0] ?? null,
      festivals,
      sites: sites.items,
      routes,
      gems,
      leaderboard: {
        top: leaderboard.data.slice(0, 3),
        me: leaderboard.me,
      },
    });
  },
});
