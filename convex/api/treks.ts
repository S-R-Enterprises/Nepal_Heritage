import { internalQuery } from "../_generated/server";
import { apiArgs } from "../lib/args";
import { fail, isRecord, ok, paged, readString } from "../lib/api";
import { requireUser, type Ctx } from "../lib/auth";
import { parsePagination } from "../lib/constants";
import { heritageImageForTrek } from "../lib/heritageImages";
import { localized, type Lang } from "../lib/i18n";

type RouteDoc = NonNullable<
  Awaited<ReturnType<typeof routeById>>
>;

async function routeById(ctx: Ctx, id: number) {
  return await ctx.db
    .query("routes")
    .withIndex("by_numeric_id", (q) => q.eq("id", id))
    .unique();
}

export async function mapRoute(ctx: Ctx, route: RouteDoc, lang: Lang) {
  const nearest = route.nearestSiteId
    ? await ctx.db
        .query("sites")
        .withIndex("by_numeric_id", (q) => q.eq("id", route.nearestSiteId!))
        .unique()
    : null;
  return {
    id: route.id,
    name: localized(lang, route.name, route.nameNe),
    region: route.region,
    difficulty: route.difficulty,
    durationDays: route.durationDays,
    description: route.description,
    coverUrl: route.coverUrl ?? heritageImageForTrek(route.name),
    nearestSite: nearest
      ? {
          id: nearest.id,
          name: localized(lang, nearest.name, nearest.nameNe),
        }
      : null,
  };
}

export const list = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const pagination = parsePagination(query);
    const q = readString(query.q)?.trim().toLowerCase();
    const region = readString(query.region);
    const difficulty = readString(query.difficulty);

    let rows = await ctx.db
      .query("routes")
      .withIndex("by_active", (idx) => idx.eq("active", true))
      .collect();
    rows = rows.filter((route) => {
      if (region && !route.region.toLowerCase().includes(region.toLowerCase())) {
        return false;
      }
      if (difficulty && route.difficulty !== difficulty) return false;
      if (q) {
        const haystack = [route.name, route.nameNe, route.region, route.description]
          .filter(Boolean)
          .join(" ")
          .toLowerCase();
        if (!haystack.includes(q)) return false;
      }
      return true;
    });
    rows.sort((a, b) =>
      a.durationDays !== b.durationDays
        ? a.durationDays - b.durationDays
        : a.name.localeCompare(b.name),
    );
    const total = rows.length;
    const page = rows.slice(pagination.skip, pagination.skip + pagination.take);
    return paged(
      await Promise.all(page.map((route) => mapRoute(ctx, route, args.lang))),
      pagination.page,
      pagination.pageSize,
      total,
    );
  },
});

export const detail = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const id = Number((isRecord(args.query) ? args.query.id : undefined) ?? 0);
    const route = await routeById(ctx, id);
    if (!route || !route.active) {
      return fail(404, "ROUTE_NOT_FOUND", "That trekking route was not found.");
    }
    return ok(await mapRoute(ctx, route, args.lang));
  },
});
