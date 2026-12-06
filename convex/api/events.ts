import { internalQuery } from "../_generated/server";
import { apiArgs } from "../lib/args";
import { fail, isRecord, ok, paged, readString } from "../lib/api";
import { requireUser, type Ctx } from "../lib/auth";
import { parsePagination } from "../lib/constants";
import { heritageImageForEvent } from "../lib/heritageImages";
import { localized, type Lang } from "../lib/i18n";
import { dateOnly, iso, startOfUtcDay, utcMidnight } from "../lib/time";

type EventDoc = NonNullable<Awaited<ReturnType<typeof eventById>>>;

async function eventById(ctx: Ctx, id: number) {
  return await ctx.db
    .query("events")
    .withIndex("by_numeric_id", (q) => q.eq("id", id))
    .unique();
}

export async function mapEvent(ctx: Ctx, event: EventDoc, lang: Lang, withDays: boolean) {
  const base = {
    id: event.id,
    name: localized(lang, event.name, event.nameNe),
    description: event.description,
    startDate: dateOnly(event.startDate),
    endDate: dateOnly(event.endDate),
    nepaliDateText: event.nepaliDateText,
    city: event.city,
    coverUrl: event.coverUrl ?? heritageImageForEvent(event.name),
    verified: Boolean(event.verifiedBy && event.verifiedAt),
    verifiedBy: event.verifiedBy ?? null,
    verifiedAt: iso(event.verifiedAt),
  };
  if (!withDays) return base;
  const days = await ctx.db
    .query("eventDays")
    .withIndex("by_event", (q) => q.eq("eventId", event.id))
    .collect();
  days.sort((a, b) => a.dayNumber - b.dayNumber);
  return {
    ...base,
    days: days.map((day) => ({
      id: day.id,
      dayNumber: day.dayNumber,
      date: dateOnly(day.date),
      title: day.title,
      place: day.place,
      latitude: day.latitude ?? null,
      longitude: day.longitude ?? null,
      startTime: day.startTime ?? null,
      notes: day.notes ?? null,
    })),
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
    const city = readString(query.city);
    const when = readString(query.when) ?? "all";
    const today = startOfUtcDay();

    let rows = await ctx.db
      .query("events")
      .withIndex("by_active", (idx) => idx.eq("active", true))
      .collect();
    rows = rows.filter((event) => {
      if (city && !event.city.toLowerCase().includes(city.toLowerCase())) {
        return false;
      }
      if (q) {
        const haystack = [event.name, event.nameNe, event.description, event.city]
          .filter(Boolean)
          .join(" ")
          .toLowerCase();
        if (!haystack.includes(q)) return false;
      }
      const start = utcMidnight(event.startDate);
      const end = utcMidnight(event.endDate);
      // "upcoming" means not yet finished, so a multi-day festival stays in
      // the list while it is still running.
      if (when === "upcoming" && end < today) return false;
      if (when === "now" && !(start <= today && end >= today)) return false;
      if (when === "past" && end >= today) return false;
      return true;
    });
    rows.sort((a, b) =>
      when === "past" ? b.startDate - a.startDate : a.startDate - b.startDate,
    );
    const total = rows.length;
    const page = rows.slice(pagination.skip, pagination.skip + pagination.take);
    return paged(
      await Promise.all(page.map((event) => mapEvent(ctx, event, args.lang, false))),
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
    const event = await eventById(ctx, id);
    if (!event || !event.active) {
      return fail(404, "EVENT_NOT_FOUND", "That festival was not found.");
    }
    return ok(await mapEvent(ctx, event, args.lang, true));
  },
});
