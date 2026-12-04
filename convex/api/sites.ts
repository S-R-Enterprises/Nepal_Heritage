import { internalQuery } from "../_generated/server";
import { apiArgs } from "../lib/args";
import {
  fail,
  isRecord,
  ok,
  paged,
  readBoolean,
  readString,
} from "../lib/api";
import { requireUser, type AppUser, type Ctx } from "../lib/auth";
import { parsePagination, ticketCategoryFor } from "../lib/constants";
import { heritageImageForSite } from "../lib/heritageImages";
import { localized, type Lang } from "../lib/i18n";

type SiteDoc = Awaited<ReturnType<typeof siteById>>;

async function siteById(ctx: Ctx, id: number) {
  return await ctx.db
    .query("sites")
    .withIndex("by_numeric_id", (q) => q.eq("id", id))
    .unique();
}

async function firstPhoto(ctx: Ctx, siteId: number) {
  return await ctx.db
    .query("sitePhotos")
    .withIndex("by_site", (q) => q.eq("siteId", siteId))
    .first();
}

async function pricesFor(ctx: Ctx, siteId: number, category: string) {
  const rows = await ctx.db
    .query("ticketTypes")
    .withIndex("by_site_active", (q) =>
      q.eq("siteId", siteId).eq("active", true),
    )
    .collect();
  return rows
    .filter((row) => row.category === category)
    .map((row) => row.priceNpr);
}

async function summary(
  ctx: Ctx,
  site: NonNullable<SiteDoc>,
  category: string,
  lang: Lang,
) {
  const photo = await firstPhoto(ctx, site.id);
  const prices = await pricesFor(ctx, site.id, category);
  return {
    id: site.id,
    name: localized(lang, site.name, site.nameNe),
    description: localized(lang, site.description, site.descriptionNe),
    latitude: site.latitude,
    longitude: site.longitude,
    address: site.address ?? null,
    heritageType: site.heritageType,
    unescoListed: site.unescoListed,
    photoUrl: photo?.url ?? heritageImageForSite(site.name),
    priceFromNpr: prices.length ? Math.min(...prices) : null,
  };
}

export async function listSiteSummaries(
  ctx: Ctx,
  user: AppUser,
  lang: Lang,
  options: { skip: number; take: number; q?: string; heritageType?: string; unescoListed?: boolean },
) {
  const category = ticketCategoryFor(user.countryCode);
  const all = await ctx.db
    .query("sites")
    .withIndex("by_active", (q) => q.eq("active", true))
    .collect();
  const q = options.q?.trim().toLowerCase();
  let rows = all.filter((site) => {
    if (options.heritageType && site.heritageType !== options.heritageType) {
      return false;
    }
    if (
      options.unescoListed !== undefined &&
      site.unescoListed !== options.unescoListed
    ) {
      return false;
    }
    if (q) {
      const haystack = [site.name, site.nameNe, site.description]
        .filter(Boolean)
        .join(" ")
        .toLowerCase();
      if (!haystack.includes(q)) return false;
    }
    return true;
  });
  rows.sort((a, b) =>
    q
      ? a.name.localeCompare(b.name)
      : a.createdAt - b.createdAt,
  );
  const total = rows.length;
  const page = rows.slice(options.skip, options.skip + options.take);
  return {
    items: await Promise.all(page.map((site) => summary(ctx, site, category, lang))),
    total,
  };
}

export const list = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const pagination = parsePagination(query);
    const result = await listSiteSummaries(ctx, auth.user, args.lang, {
      skip: pagination.skip,
      take: pagination.take,
      q: readString(query.q),
      heritageType: readString(query.heritageType),
      unescoListed: readBoolean(query.unescoListed),
    });
    return paged(result.items, pagination.page, pagination.pageSize, result.total);
  },
});

export const detail = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const id = Number((isRecord(args.query) ? args.query.id : undefined) ?? args.body);
    const site = await siteById(ctx, id);
    if (!site || !site.active) {
      return fail(404, "SITE_NOT_FOUND", "That heritage site was not found.");
    }
    const category = ticketCategoryFor(auth.user.countryCode);
    const photos = await ctx.db
      .query("sitePhotos")
      .withIndex("by_site", (q) => q.eq("siteId", site.id))
      .collect();
    photos.sort((a, b) => a.sortOrder - b.sortOrder);
    const hotels = await ctx.db
      .query("hotels")
      .withIndex("by_site", (q) => q.eq("siteId", site.id))
      .collect();
    hotels.sort((a, b) => {
      if (a.sponsored !== b.sponsored) return a.sponsored ? -1 : 1;
      return a.name.localeCompare(b.name);
    });
    const ticketRows = await ctx.db
      .query("ticketTypes")
      .withIndex("by_site_active", (q) =>
        q.eq("siteId", site.id).eq("active", true),
      )
      .collect();
    const tickets = ticketRows
      .filter((row) => row.category === category)
      .sort((a, b) => a.priceNpr - b.priceNpr);
    return ok({
      id: site.id,
      name: localized(args.lang, site.name, site.nameNe),
      nameNe: site.nameNe ?? null,
      description: localized(args.lang, site.description, site.descriptionNe),
      descriptionNe: site.descriptionNe ?? null,
      latitude: site.latitude,
      longitude: site.longitude,
      address: site.address ?? null,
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
        starGrade: hotel.starGrade ?? null,
        locallyOwned: hotel.locallyOwned,
        sponsored: hotel.sponsored,
        licenseVerified: hotel.licenseVerified,
        contact: hotel.contact ?? null,
        url: hotel.url ?? null,
      })),
      ticketTypes: tickets.map((ticket) => ({
        id: ticket.id,
        name: ticket.name,
        category: ticket.category,
        priceNpr: ticket.priceNpr,
        dailyCapacity: ticket.dailyCapacity ?? null,
      })),
      priceFromNpr: tickets.length
        ? Math.min(...tickets.map((ticket) => ticket.priceNpr))
        : null,
    });
  },
});

export const ticketTypes = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const id = Number((isRecord(args.query) ? args.query.id : undefined) ?? 0);
    const site = await siteById(ctx, id);
    if (!site || !site.active) {
      return fail(404, "SITE_NOT_FOUND", "That heritage site was not found.");
    }
    const category = ticketCategoryFor(auth.user.countryCode);
    const rows = await ctx.db
      .query("ticketTypes")
      .withIndex("by_site_active", (q) =>
        q.eq("siteId", site.id).eq("active", true),
      )
      .collect();
    return ok(
      rows
        .filter((row) => row.category === category)
        .sort((a, b) => a.priceNpr - b.priceNpr)
        .map((ticket) => ({
          id: ticket.id,
          name: ticket.name,
          category: ticket.category,
          priceNpr: ticket.priceNpr,
          dailyCapacity: ticket.dailyCapacity ?? null,
        })),
    );
  },
});

export const hotels = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const id = Number((isRecord(args.query) ? args.query.id : undefined) ?? 0);
    const site = await siteById(ctx, id);
    if (!site || !site.active) {
      return fail(404, "SITE_NOT_FOUND", "That heritage site was not found.");
    }
    const rows = await ctx.db
      .query("hotels")
      .withIndex("by_site", (q) => q.eq("siteId", site.id))
      .collect();
    rows.sort((a, b) => {
      if (a.sponsored !== b.sponsored) return a.sponsored ? -1 : 1;
      return a.name.localeCompare(b.name);
    });
    return ok(
      rows.map((hotel) => ({
        id: hotel.id,
        name: hotel.name,
        hotelType: hotel.hotelType,
        starGrade: hotel.starGrade ?? null,
        locallyOwned: hotel.locallyOwned,
        sponsored: hotel.sponsored,
        licenseVerified: hotel.licenseVerified,
        contact: hotel.contact ?? null,
        url: hotel.url ?? null,
      })),
    );
  },
});
