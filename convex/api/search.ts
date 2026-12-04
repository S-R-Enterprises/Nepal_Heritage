import { internalQuery } from "../_generated/server";
import { apiArgs } from "../lib/args";
import { isRecord, ok, raw, readString } from "../lib/api";
import { requireUser, type Ctx } from "../lib/auth";
import { heritageImageForEvent, heritageImageForSite, heritageImageForTrek } from "../lib/heritageImages";
import { localized } from "../lib/i18n";
import { dateOnly, iso } from "../lib/time";

export const search = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const q = (readString(query.q) ?? "").trim().toLowerCase();
    if (!q) {
      return raw({ error: { code: "VALIDATION_ERROR", message: "Enter a search term." } }, 400);
    }
    const type = readString(query.type) ?? "all";
    const limitRaw = Number(query.limit);
    const limit =
      Number.isFinite(limitRaw) && limitRaw >= 1
        ? Math.min(Math.floor(limitRaw), 30)
        : 10;

    const results: Array<{
      type: "site" | "route" | "event";
      id: number;
      title: string;
      subtitle: string | null;
      meta: Record<string, unknown>;
      photoUrl: string | null;
    }> = [];

    if (type === "all" || type === "site") {
      const sites = await ctx.db
        .query("sites")
        .withIndex("by_active", (idx) => idx.eq("active", true))
        .collect();
      for (const site of sites) {
        const haystack = [site.name, site.nameNe, site.description, site.address]
          .filter(Boolean)
          .join(" ")
          .toLowerCase();
        if (!haystack.includes(q)) continue;
        const photo = await ctx.db
          .query("sitePhotos")
          .withIndex("by_site", (idx) => idx.eq("siteId", site.id))
          .first();
        results.push({
          type: "site",
          id: site.id,
          title: localized(args.lang, site.name, site.nameNe),
          subtitle: site.address ?? null,
          meta: {
            heritageType: site.heritageType,
            unescoListed: site.unescoListed,
          },
          photoUrl: photo?.url ?? heritageImageForSite(site.name),
        });
      }
    }

    if (type === "all" || type === "route") {
      const routes = await ctx.db
        .query("routes")
        .withIndex("by_active", (idx) => idx.eq("active", true))
        .collect();
      for (const route of routes) {
        const haystack = [route.name, route.nameNe, route.region, route.description]
          .filter(Boolean)
          .join(" ")
          .toLowerCase();
        if (!haystack.includes(q)) continue;
        results.push({
          type: "route",
          id: route.id,
          title: localized(args.lang, route.name, route.nameNe),
          subtitle: route.region,
          meta: {
            difficulty: route.difficulty,
            durationDays: route.durationDays,
          },
          photoUrl: route.coverUrl ?? heritageImageForTrek(route.name),
        });
      }
    }

    if (type === "all" || type === "event") {
      const events = await ctx.db
        .query("events")
        .withIndex("by_active", (idx) => idx.eq("active", true))
        .collect();
      for (const event of events) {
        const haystack = [event.name, event.nameNe, event.description, event.city]
          .filter(Boolean)
          .join(" ")
          .toLowerCase();
        if (!haystack.includes(q)) continue;
        results.push({
          type: "event",
          id: event.id,
          title: localized(args.lang, event.name, event.nameNe),
          subtitle: event.city,
          meta: {
            startDate: dateOnly(event.startDate),
            endDate: dateOnly(event.endDate),
            verified: Boolean(event.verifiedBy && event.verifiedAt),
          },
          photoUrl: event.coverUrl ?? heritageImageForEvent(event.name),
        });
      }
    }

    results.sort((a, b) => a.title.localeCompare(b.title));
    const sliced = results.slice(0, limit);
    return raw({ data: sliced, total: sliced.length });
  },
});
