import { notFound, ok } from "../lib/errors";
import { requireUser } from "../lib/auth";
import type { AppLanguage } from "../lib/i18n";
import { languageFrom, localized } from "../lib/i18n";
import { paginate, parsePagination } from "../lib/pagination";
import { iso } from "../lib/time";
import { startOfUtcDay } from "../lib/time";
import { queryBoolean, qString } from "../lib/validate";
import { ticketCategoryFor } from "../lib/constants";
import {
  heritageImageForEvent,
  heritageImageForSite,
  heritageImageForTrek,
} from "../lib/images";
import type { QueryCtx } from "../_generated/server";
import type { QueryHandler } from "./types";

function num(value: number | null | undefined): number | null {
  return value === null || value === undefined ? null : value;
}

async function firstPhotoUrl(ctx: QueryCtx, siteId: number): Promise<string | null> {
  const photo = await ctx.db
    .query("sitePhotos")
    .withIndex("by_site_sort", (q) => q.eq("siteId", siteId))
    .first();
  return photo?.url ?? null;
}

async function siteTicketPrices(
  ctx: QueryCtx,
  siteId: number,
  category: ReturnType<typeof ticketCategoryFor>,
): Promise<number[]> {
  const tickets = await ctx.db
    .query("ticketTypes")
    .withIndex("by_site_active_category", (q) =>
      q.eq("siteId", siteId).eq("active", true).eq("category", category),
    )
    .collect();
  return tickets.map((ticket) => ticket.priceNpr);
}

async function mapSiteSummary(
  ctx: QueryCtx,
  site: {
    id: number;
    name: string;
    nameNe: string | null;
    description: string;
    descriptionNe: string | null;
    latitude: number;
    longitude: number;
    address: string | null;
    heritageType: string;
    unescoListed: boolean;
  },
  lang: AppLanguage,
  category: ReturnType<typeof ticketCategoryFor>,
) {
  const prices = await siteTicketPrices(ctx, site.id, category);
  const photoUrl = (await firstPhotoUrl(ctx, site.id)) ?? heritageImageForSite(site.name);
  return {
    id: site.id,
    name: localized(lang, site.name, site.nameNe),
    description: localized(lang, site.description, site.descriptionNe),
    latitude: site.latitude,
    longitude: site.longitude,
    address: site.address,
    heritageType: site.heritageType,
    unescoListed: site.unescoListed,
    photoUrl,
    priceFromNpr: prices.length ? Math.min(...prices) : null,
  };
}

/** GET /sites */
export const listSites: QueryHandler = async ({ ctx, user, query, headers }) => {
  const current = requireUser(user);
  const lang = languageFrom(headers);
  const pagination = parsePagination(query);
  const category = ticketCategoryFor(current.countryCode);

  const q = qString(query.q)?.toLowerCase();
  const heritageType = qString(query.heritageType);
  const unescoListed = queryBoolean(query.unescoListed);

  let sites = await ctx.db
    .query("sites")
    .withIndex("by_active_createdAt", (index) => index.eq("active", true))
    .collect();

  if (heritageType) sites = sites.filter((site) => site.heritageType === heritageType);
  if (unescoListed !== undefined) sites = sites.filter((site) => site.unescoListed === unescoListed);
  if (q) {
    sites = sites.filter(
      (site) =>
        site.name.toLowerCase().includes(q) ||
        (site.nameNe ?? "").toLowerCase().includes(q) ||
        site.description.toLowerCase().includes(q),
    );
  }

  sites.sort((a, b) => (q ? a.name.localeCompare(b.name) : a.createdAt - b.createdAt));

  const page = sites.slice(pagination.skip, pagination.skip + pagination.take);
  const data = [];
  for (const site of page) data.push(await mapSiteSummary(ctx, site, lang, category));

  return ok(paginate(data, { ...pagination, skip: 0 }, sites.length));
};

/** GET /sites/:id */
export const siteDetail: QueryHandler = async ({ ctx, user, params, headers }) => {
  const current = requireUser(user);
  const lang = languageFrom(headers);
  const id = Number(params.id);
  const category = ticketCategoryFor(current.countryCode);

  const site = await ctx.db
    .query("sites")
    .withIndex("by_legacyId", (q) => q.eq("id", id))
    .unique();
  if (!site || !site.active) {
    throw notFound("SITE_NOT_FOUND", "That heritage site was not found.");
  }

  const photos = await ctx.db
    .query("sitePhotos")
    .withIndex("by_site_sort", (q) => q.eq("siteId", id))
    .collect();

  const hotels = await ctx.db
    .query("hotels")
    .withIndex("by_site_sponsored_name", (q) => q.eq("siteId", id))
    .collect();
  hotels.sort((a, b) => Number(b.sponsored) - Number(a.sponsored) || a.name.localeCompare(b.name));

  const tickets = await ctx.db
    .query("ticketTypes")
    .withIndex("by_site_active_category", (q) =>
      q.eq("siteId", id).eq("active", true).eq("category", category),
    )
    .collect();
  tickets.sort((a, b) => a.priceNpr - b.priceNpr);

  return ok({
    data: {
      id: site.id,
      name: localized(lang, site.name, site.nameNe),
      nameNe: site.nameNe,
      description: localized(lang, site.description, site.descriptionNe),
      descriptionNe: site.descriptionNe,
      latitude: site.latitude,
      longitude: site.longitude,
      address: site.address,
      heritageType: site.heritageType,
      unescoListed: site.unescoListed,
      photos: photos.map((photo) => ({
        id: photo.id,
        url: photo.url,
        sortOrder: photo.sortOrder,
      })),
      hotels: hotels.map((hotel) => ({
        id: hotel.id,
        name: hotel.name,
        hotelType: hotel.hotelType,
        starGrade: num(hotel.starGrade),
        locallyOwned: hotel.locallyOwned,
        sponsored: hotel.sponsored,
        licenseVerified: hotel.licenseVerified,
        contact: hotel.contact,
        url: hotel.url,
      })),
      ticketTypes: tickets.map((ticket) => ({
        id: ticket.id,
        name: ticket.name,
        category: ticket.category,
        priceNpr: ticket.priceNpr,
        dailyCapacity: num(ticket.dailyCapacity),
      })),
      priceFromNpr: tickets.length ? Math.min(...tickets.map((ticket) => ticket.priceNpr)) : null,
    },
  });
};

/** GET /sites/:id/ticket-types */
export const siteTicketTypes: QueryHandler = async ({ ctx, user, params }) => {
  const current = requireUser(user);
  const id = Number(params.id);
  const category = ticketCategoryFor(current.countryCode);

  const site = await ctx.db
    .query("sites")
    .withIndex("by_legacyId", (q) => q.eq("id", id))
    .unique();
  if (!site || !site.active) {
    throw notFound("SITE_NOT_FOUND", "That heritage site was not found.");
  }

  const tickets = await ctx.db
    .query("ticketTypes")
    .withIndex("by_site_active_category", (q) =>
      q.eq("siteId", id).eq("active", true).eq("category", category),
    )
    .collect();
  tickets.sort((a, b) => a.priceNpr - b.priceNpr);

  return ok({
    data: tickets.map((ticket) => ({
      id: ticket.id,
      name: ticket.name,
      category: ticket.category,
      priceNpr: ticket.priceNpr,
      dailyCapacity: num(ticket.dailyCapacity),
    })),
  });
};

/** GET /sites/:id/hotels */
export const siteHotels: QueryHandler = async ({ ctx, user, params }) => {
  requireUser(user);
  const id = Number(params.id);
  const site = await ctx.db
    .query("sites")
    .withIndex("by_legacyId", (q) => q.eq("id", id))
    .unique();
  if (!site || !site.active) {
    throw notFound("SITE_NOT_FOUND", "That heritage site was not found.");
  }

  const hotels = await ctx.db
    .query("hotels")
    .withIndex("by_site_sponsored_name", (q) => q.eq("siteId", id))
    .collect();
  hotels.sort((a, b) => Number(b.sponsored) - Number(a.sponsored) || a.name.localeCompare(b.name));

  return ok({
    data: hotels.map((hotel) => ({
      id: hotel.id,
      name: hotel.name,
      hotelType: hotel.hotelType,
      starGrade: num(hotel.starGrade),
      locallyOwned: hotel.locallyOwned,
      sponsored: hotel.sponsored,
      licenseVerified: hotel.licenseVerified,
      contact: hotel.contact,
      url: hotel.url,
    })),
  });
};

/** GET /routes */
export const listRoutes: QueryHandler = async ({ ctx, user, query, headers }) => {
  requireUser(user);
  const lang = languageFrom(headers);
  const pagination = parsePagination(query);
  const q = qString(query.q)?.toLowerCase();
  const region = qString(query.region)?.toLowerCase();
  const difficulty = qString(query.difficulty);

  let routes = await ctx.db
    .query("routes")
    .withIndex("by_active_duration", (index) => index.eq("active", true))
    .collect();

  if (region) routes = routes.filter((route) => route.region.toLowerCase().includes(region));
  if (difficulty) routes = routes.filter((route) => route.difficulty === difficulty);
  if (q) {
    routes = routes.filter(
      (route) =>
        route.name.toLowerCase().includes(q) ||
        (route.nameNe ?? "").toLowerCase().includes(q) ||
        route.region.toLowerCase().includes(q) ||
        route.description.toLowerCase().includes(q),
    );
  }
  routes.sort((a, b) => a.durationDays - b.durationDays || a.name.localeCompare(b.name));

  const page = routes.slice(pagination.skip, pagination.skip + pagination.take);
  const data = [];
  for (const route of page) {
    const nearestSite = route.nearestSiteId
      ? await ctx.db
          .query("sites")
          .withIndex("by_legacyId", (q) => q.eq("id", route.nearestSiteId as number))
          .unique()
      : null;
    data.push({
      id: route.id,
      name: localized(lang, route.name, route.nameNe),
      region: route.region,
      difficulty: route.difficulty,
      durationDays: route.durationDays,
      description: route.description,
      coverUrl: route.coverUrl ?? heritageImageForTrek(route.name),
      nearestSite: nearestSite
        ? {
            id: nearestSite.id,
            name: localized(lang, nearestSite.name, nearestSite.nameNe),
          }
        : null,
    });
  }

  return ok(paginate(data, { ...pagination, skip: 0 }, routes.length));
};

/** GET /routes/:id */
export const routeDetail: QueryHandler = async ({ ctx, user, params, headers }) => {
  requireUser(user);
  const lang = languageFrom(headers);
  const id = Number(params.id);
  const route = await ctx.db
    .query("routes")
    .withIndex("by_legacyId", (q) => q.eq("id", id))
    .unique();
  if (!route || !route.active) {
    throw notFound("ROUTE_NOT_FOUND", "That trekking route was not found.");
  }
  const nearestSite = route.nearestSiteId
    ? await ctx.db
        .query("sites")
        .withIndex("by_legacyId", (q) => q.eq("id", route.nearestSiteId as number))
        .unique()
    : null;

  return ok({
    data: {
      id: route.id,
      name: localized(lang, route.name, route.nameNe),
      region: route.region,
      difficulty: route.difficulty,
      durationDays: route.durationDays,
      description: route.description,
      coverUrl: route.coverUrl ?? heritageImageForTrek(route.name),
      nearestSite: nearestSite
        ? {
            id: nearestSite.id,
            name: localized(lang, nearestSite.name, nearestSite.nameNe),
          }
        : null,
    },
  });
};

function mapEvent(
  event: {
    id: number;
    name: string;
    nameNe: string | null;
    description: string;
    startDate: number;
    endDate: number;
    nepaliDateText: string;
    city: string;
    coverUrl: string | null;
    verifiedBy: string | null;
    verifiedAt: number | null;
  },
  lang: AppLanguage,
  days?: Array<{
    id: number;
    dayNumber: number;
    date: number;
    title: string;
    place: string;
    latitude: number | null;
    longitude: number | null;
    startTime: number | null;
    notes: string | null;
  }>,
) {
  const view: Record<string, unknown> = {
    id: event.id,
    name: localized(lang, event.name, event.nameNe),
    description: event.description,
    startDate: iso(event.startDate),
    endDate: iso(event.endDate),
    nepaliDateText: event.nepaliDateText,
    city: event.city,
    coverUrl: event.coverUrl ?? heritageImageForEvent(event.name),
    verified: Boolean(event.verifiedBy && event.verifiedAt),
    verifiedBy: event.verifiedBy,
    verifiedAt: iso(event.verifiedAt),
  };
  if (days) {
    view.days = days.map((day) => ({
      id: day.id,
      dayNumber: day.dayNumber,
      date: iso(day.date),
      title: day.title,
      place: day.place,
      latitude: day.latitude,
      longitude: day.longitude,
      startTime: iso(day.startTime),
      notes: day.notes,
    }));
  }
  return view;
}

/** GET /events */
export const listEvents: QueryHandler = async ({ ctx, user, query, headers }) => {
  requireUser(user);
  const lang = languageFrom(headers);
  const pagination = parsePagination(query);
  const when = qString(query.when) ?? "all";
  const city = qString(query.city)?.toLowerCase();
  const q = qString(query.q)?.toLowerCase();
  const today = startOfUtcDay();

  let events = await ctx.db
    .query("events")
    .withIndex("by_active_startDate", (index) => index.eq("active", true))
    .collect();

  if (city) events = events.filter((event) => event.city.toLowerCase().includes(city));
  if (q) {
    events = events.filter(
      (event) =>
        event.name.toLowerCase().includes(q) ||
        (event.nameNe ?? "").toLowerCase().includes(q) ||
        event.description.toLowerCase().includes(q) ||
        event.city.toLowerCase().includes(q),
    );
  }
  if (when === "upcoming") events = events.filter((event) => event.startDate >= today);
  if (when === "now") {
    events = events.filter((event) => event.startDate <= today && event.endDate >= today);
  }
  if (when === "past") events = events.filter((event) => event.endDate < today);

  events.sort((a, b) =>
    when === "past" ? b.startDate - a.startDate : a.startDate - b.startDate,
  );

  const page = events.slice(pagination.skip, pagination.skip + pagination.take);
  return ok(
    paginate(
      page.map((event) => mapEvent(event, lang)),
      { ...pagination, skip: 0 },
      events.length,
    ),
  );
};

/** GET /events/:id */
export const eventDetail: QueryHandler = async ({ ctx, user, params, headers }) => {
  requireUser(user);
  const lang = languageFrom(headers);
  const id = Number(params.id);
  const event = await ctx.db
    .query("events")
    .withIndex("by_legacyId", (q) => q.eq("id", id))
    .unique();
  if (!event || !event.active) {
    throw notFound("EVENT_NOT_FOUND", "That festival was not found.");
  }
  const days = await ctx.db
    .query("eventDays")
    .withIndex("by_event_day", (q) => q.eq("eventId", id))
    .collect();
  days.sort((a, b) => a.dayNumber - b.dayNumber);
  return ok({ data: mapEvent(event, lang, days) });
};

/** GET /search */
export const search: QueryHandler = async ({ ctx, user, query, headers }) => {
  requireUser(user);
  const lang = languageFrom(headers);
  const q = qString(query.q) ?? "";
  const needle = q.toLowerCase();
  const limit = Math.min(Math.max(Number(query.limit) || 10, 1), 50);
  const type = qString(query.type) ?? "all";
  const results: Array<Record<string, unknown>> = [];

  if (type === "all" || type === "site") {
    const sites = await ctx.db
      .query("sites")
      .withIndex("by_active_createdAt", (index) => index.eq("active", true))
      .collect();
    const matched = sites
      .filter(
        (site) =>
          site.name.toLowerCase().includes(needle) ||
          (site.nameNe ?? "").toLowerCase().includes(needle) ||
          site.description.toLowerCase().includes(needle) ||
          (site.address ?? "").toLowerCase().includes(needle),
      )
      .sort((a, b) => a.name.localeCompare(b.name))
      .slice(0, limit);

    for (const site of matched) {
      const photo = await firstPhotoUrl(ctx, site.id);
      results.push({
        type: "site",
        id: site.id,
        title: localized(lang, site.name, site.nameNe),
        subtitle: site.address,
        meta: { heritageType: site.heritageType, unescoListed: site.unescoListed },
        photoUrl: photo ?? heritageImageForSite(site.name),
      });
    }
  }

  if (type === "all" || type === "route") {
    const routes = await ctx.db
      .query("routes")
      .withIndex("by_active_duration", (index) => index.eq("active", true))
      .collect();
    const matched = routes
      .filter(
        (route) =>
          route.name.toLowerCase().includes(needle) ||
          (route.nameNe ?? "").toLowerCase().includes(needle) ||
          route.region.toLowerCase().includes(needle) ||
          route.description.toLowerCase().includes(needle),
      )
      .sort((a, b) => a.name.localeCompare(b.name))
      .slice(0, limit);

    for (const route of matched) {
      results.push({
        type: "route",
        id: route.id,
        title: localized(lang, route.name, route.nameNe),
        subtitle: route.region,
        meta: { difficulty: route.difficulty, durationDays: route.durationDays },
        photoUrl: route.coverUrl ?? heritageImageForTrek(route.name),
      });
    }
  }

  if (type === "all" || type === "event") {
    const events = await ctx.db
      .query("events")
      .withIndex("by_active_startDate", (index) => index.eq("active", true))
      .collect();
    const matched = events
      .filter(
        (event) =>
          event.name.toLowerCase().includes(needle) ||
          (event.nameNe ?? "").toLowerCase().includes(needle) ||
          event.description.toLowerCase().includes(needle) ||
          event.city.toLowerCase().includes(needle),
      )
      .sort((a, b) => a.startDate - b.startDate)
      .slice(0, limit);

    for (const event of matched) {
      results.push({
        type: "event",
        id: event.id,
        title: localized(lang, event.name, event.nameNe),
        subtitle: `${event.city} · ${event.nepaliDateText}`,
        meta: {
          startDate: iso(event.startDate),
          endDate: iso(event.endDate),
          verified: Boolean(event.verifiedBy && event.verifiedAt),
        },
        photoUrl: event.coverUrl ?? heritageImageForEvent(event.name),
      });
    }
  }

  return ok({ data: results, total: results.length });
};

/** Shared progress projection used by /home, /me/progress and tests. */
export async function computeProgress(ctx: QueryCtx, userId: number) {
  const user = await ctx.db
    .query("users")
    .withIndex("by_legacyId", (q) => q.eq("id", userId))
    .unique();
  if (!user) throw notFound("USER_NOT_FOUND", "Your profile could not be found.");

  const levels = await ctx.db.query("levels").withIndex("by_levelNo").collect();
  levels.sort((a, b) => a.levelNo - b.levelNo);

  const visits = await ctx.db
    .query("visits")
    .withIndex("by_user_visitedAt", (q) => q.eq("userId", userId))
    .collect();

  const badges = await ctx.db
    .query("userBadges")
    .withIndex("by_user_earnedAt", (q) => q.eq("userId", userId))
    .collect();

  const xpEvents = await ctx.db
    .query("xpEvents")
    .withIndex("by_user_createdAt", (q) => q.eq("userId", userId))
    .collect();

  const currentLevel = levels.find((level) => level.levelNo === user.levelNo);
  const nextLevel = levels.find((level) => level.levelNo > user.levelNo) ?? null;

  const seen = new Set<number>();
  const stamps: Array<Record<string, unknown>> = [];
  for (const visit of visits) {
    if (seen.has(visit.siteId)) continue;
    seen.add(visit.siteId);
    const site = await ctx.db
      .query("sites")
      .withIndex("by_legacyId", (q) => q.eq("id", visit.siteId))
      .unique();
    stamps.push({
      siteId: visit.siteId,
      name: site?.name ?? "",
      nameNe: site?.nameNe ?? null,
      visitedAt: iso(visit.visitedAt),
    });
  }

  const badgeViews = [];
  for (const entry of badges) {
    const badge = await ctx.db
      .query("badges")
      .withIndex("by_legacyId", (q) => q.eq("id", entry.badgeId))
      .unique();
    if (badge) {
      badgeViews.push({
        code: badge.code,
        name: badge.name,
        description: badge.description,
        earnedAt: iso(entry.earnedAt),
      });
    }
  }

  return {
    user: {
      id: user.id,
      name: user.name,
      nickname: user.nickname,
      totalXp: user.totalXp,
      levelNo: user.levelNo,
      leaderboardOptIn: user.leaderboardOptIn,
    },
    level: {
      levelNo: user.levelNo,
      name: currentLevel?.name ?? "Traveller",
      xpRequired: currentLevel?.xpRequired ?? 0,
      next: nextLevel
        ? {
            levelNo: nextLevel.levelNo,
            name: nextLevel.name,
            xpRequired: nextLevel.xpRequired,
          }
        : null,
      xpIntoLevel: Math.max(0, user.totalXp - (currentLevel?.xpRequired ?? 0)),
      xpForNext: nextLevel
        ? Math.max(1, nextLevel.xpRequired - (currentLevel?.xpRequired ?? 0))
        : null,
    },
    levels: levels.map((level) => ({
      levelNo: level.levelNo,
      name: level.name,
      xpRequired: level.xpRequired,
      achieved: user.totalXp >= level.xpRequired,
      current: level.levelNo === user.levelNo,
    })),
    stats: {
      siteVisits: visits.length,
      sitesVisited: stamps.length,
      eventCheckins: xpEvents.filter((event) => event.type === "event_checkin").length,
      treksCompleted: xpEvents.filter((event) => event.type === "trek_complete").length,
      badges: badgeViews.length,
    },
    stamps,
    badges: badgeViews,
    recentXp: xpEvents
      .sort((a, b) => b.createdAt - a.createdAt)
      .slice(0, 10)
      .map((event) => ({
        id: event.id,
        type: event.type,
        points: event.points,
        createdAt: iso(event.createdAt),
      })),
  };
}

/** Shared leaderboard projection. */
export async function computeLeaderboard(
  ctx: QueryCtx,
  userId: number,
  period: "month" | "season" | "all",
  scope = "global",
) {
  const me = await ctx.db
    .query("users")
    .withIndex("by_legacyId", (q) => q.eq("id", userId))
    .unique();
  if (!me) throw notFound("USER_NOT_FOUND", "Your profile could not be found.");

  if (period === "all") {
    let users = await ctx.db
      .query("users")
      .withIndex("by_leaderboard", (q) => q.eq("leaderboardOptIn", true))
      .collect();
    users = users.filter((user) => !user.deletedAt);
    users.sort((a, b) => b.totalXp - a.totalXp || a.createdAt - b.createdAt);
    users = users.slice(0, 50);

    const data = users.map((user, index) => ({
      rank: index + 1,
      userId: user.id,
      name: user.nickname ?? user.name,
      totalXp: user.totalXp,
      levelNo: user.levelNo,
      isMe: user.id === userId,
    }));

    return {
      period,
      scope,
      data,
      me: me.leaderboardOptIn
        ? {
            rank: data.find((entry) => entry.isMe)?.rank ?? null,
            totalXp: me.totalXp,
            optedIn: true,
          }
        : { rank: null, totalXp: me.totalXp, optedIn: false },
    };
  }

  const nowMs = Date.now();
  const d = new Date(nowMs);
  const since =
    period === "month"
      ? Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), 1)
      : nowMs - 90 * 86_400_000;

  const xpEvents = await ctx.db
    .query("xpEvents")
    .withIndex("by_createdAt", (q) => q.gte("createdAt", since))
    .collect();

  const points = new Map<number, number>();
  for (const event of xpEvents) {
    points.set(event.userId, (points.get(event.userId) ?? 0) + event.points);
  }

  let optedIn = await ctx.db
    .query("users")
    .withIndex("by_leaderboard", (q) => q.eq("leaderboardOptIn", true))
    .collect();
  optedIn = optedIn.filter((user) => !user.deletedAt);

  const ranked = optedIn
    .map((user) => ({
      userId: user.id,
      name: user.nickname ?? user.name,
      totalXp: points.get(user.id) ?? 0,
      levelNo: user.levelNo,
      createdAt: user.createdAt,
    }))
    .sort((a, b) => b.totalXp - a.totalXp || a.createdAt - b.createdAt);

  const data = ranked.slice(0, 50).map((entry, index) => ({
    rank: index + 1,
    userId: entry.userId,
    name: entry.name,
    totalXp: entry.totalXp,
    levelNo: entry.levelNo,
    isMe: entry.userId === userId,
  }));

  const myIndex = ranked.findIndex((entry) => entry.userId === userId);
  const myXp = points.get(userId) ?? 0;
  return {
    period,
    scope,
    data,
    me: me.leaderboardOptIn
      ? { rank: myIndex >= 0 ? myIndex + 1 : ranked.length + 1, totalXp: myXp, optedIn: true }
      : { rank: null, totalXp: myXp, optedIn: false },
  };
}

/** GET /me/progress */
export const myProgress: QueryHandler = async ({ ctx, user }) => {
  const current = requireUser(user);
  return ok({ data: await computeProgress(ctx, current.id) });
};

/** GET /leaderboard */
export const leaderboard: QueryHandler = async ({ ctx, user, query }) => {
  const current = requireUser(user);
  const period = (qString(query.period) ?? "all") as "month" | "season" | "all";
  const scope = qString(query.scope) ?? "global";
  return ok(await computeLeaderboard(ctx, current.id, period, scope));
};

/** GET /levels */
export const levels: QueryHandler = async ({ ctx, user }) => {
  requireUser(user);
  const rows = await ctx.db.query("levels").withIndex("by_levelNo").collect();
  rows.sort((a, b) => a.levelNo - b.levelNo);
  return ok({
    data: rows.map((row) => ({
      levelNo: row.levelNo,
      name: row.name,
      xpRequired: row.xpRequired,
      createdAt: iso(row.createdAt),
    })),
  });
};

/** GET /home */
export const home: QueryHandler = async ({ ctx, user, headers }) => {
  const current = requireUser(user);
  const lang = languageFrom(headers);
  const pagination = { page: 1, pageSize: 6, skip: 0, take: 6 };
  const category = ticketCategoryFor(current.countryCode);

  const progress = await computeProgress(ctx, current.id);

  const activeSites = await ctx.db
    .query("sites")
    .withIndex("by_active_createdAt", (index) => index.eq("active", true))
    .collect();
  activeSites.sort((a, b) => a.createdAt - b.createdAt);
  const siteData = [];
  for (const site of activeSites.slice(0, pagination.take)) {
    siteData.push(await mapSiteSummary(ctx, site, lang, category));
  }

  const activeRoutes = await ctx.db
    .query("routes")
    .withIndex("by_active_duration", (index) => index.eq("active", true))
    .collect();
  activeRoutes.sort((a, b) => a.durationDays - b.durationDays || a.name.localeCompare(b.name));
  const routeData = activeRoutes.slice(0, 5).map((route) => ({
    id: route.id,
    name: localized(lang, route.name, route.nameNe),
    region: route.region,
    difficulty: route.difficulty,
    durationDays: route.durationDays,
    description: route.description,
    coverUrl: route.coverUrl ?? heritageImageForTrek(route.name),
    nearestSite: null,
  }));

  const today = startOfUtcDay();
  const festivals = await ctx.db
    .query("events")
    .withIndex("by_active_startDate", (index) => index.eq("active", true))
    .collect();
  festivals.sort((a, b) => a.startDate - b.startDate);
  const upcoming = festivals.filter((event) => event.startDate >= today).slice(0, 4);
  const festivalData = upcoming.map((event) => mapEvent(event, lang));

  const gems = await ctx.db
    .query("gems")
    .withIndex("by_status_createdAt", (q) => q.eq("status", "approved"))
    .order("desc")
    .take(4);
  const gemData = [];
  for (const gem of gems) {
    gemData.push(await mapGemForHome(ctx, gem));
  }

  const leaderboardView = await computeLeaderboard(ctx, current.id, "all", "global");

  return ok({
    data: {
      user: {
        id: current.id,
        name: current.name,
        nickname: current.nickname,
        countryCode: current.countryCode,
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
      upcomingEvent: festivalData[0] ?? null,
      festivals: festivalData,
      sites: siteData,
      routes: routeData,
      gems: gemData,
      leaderboard: {
        top: leaderboardView.data.slice(0, 3),
        me: leaderboardView.me,
      },
    },
  });
};

async function mapGemForHome(
  ctx: QueryCtx,
  gem: {
    id: number;
    name: string;
    description: string;
    category: string;
    latitude: number;
    longitude: number;
    status: string;
    reviewNote: string | null;
    createdAt: number;
    clientUuid: string | null;
    flags: string[];
    publishedAt: number | null;
    isSacred: boolean;
    submittedBy: number;
  },
) {
  const photos = await ctx.db
    .query("gemPhotos")
    .withIndex("by_gemId", (q) => q.eq("gemId", gem.id))
    .collect();
  const submitter = await ctx.db
    .query("users")
    .withIndex("by_legacyId", (q) => q.eq("id", gem.submittedBy))
    .unique();
  const sensitive = gem.isSacred || gem.flags.includes("sacred_or_private");
  const round = (value: number) => Math.round(value * 1000) / 1000;
  return {
    id: gem.id,
    name: gem.name,
    description: gem.description,
    category: gem.category,
    latitude: sensitive ? round(gem.latitude) : gem.latitude,
    longitude: sensitive ? round(gem.longitude) : gem.longitude,
    status: gem.status,
    reviewNote: gem.reviewNote,
    createdAt: iso(gem.createdAt),
    photos: photos
      .filter((photo) => !photo.storageKey || photo.status === "ready")
      .map((photo) => ({ id: photo.id, url: photo.url })),
    submittedBy: submitter?.nickname ?? submitter?.name ?? "",
    localUuid: gem.clientUuid,
    flags: gem.flags,
    publishedAt: iso(gem.publishedAt),
  };
}

/** GET /health */
export const health: QueryHandler = async () => {
  return ok({
    status: "ok",
    service: "nepal-heritage-api",
    environment: "production",
    timestamp: new Date().toISOString(),
    uptimeSeconds: 0,
  });
};
