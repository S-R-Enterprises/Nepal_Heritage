import { internalMutation, internalQuery } from "../_generated/server";
import { apiArgs } from "../lib/args";
import {
  fail,
  isRecord,
  ok,
  paged,
  readBoolean,
  readNumber,
  readString,
  validationError,
} from "../lib/api";
import { displayName, requireRole, type Ctx } from "../lib/auth";
import { writeAudit } from "../lib/audit";
import { parsePagination } from "../lib/constants";
import { nextId } from "../lib/ids";
import { iso, startOfUtcDay } from "../lib/time";
import type { Doc } from "../_generated/dataModel";

function mapTicketType(ticket: Doc<"ticketTypes">) {
  return {
    id: ticket.id,
    name: ticket.name,
    category: ticket.category,
    priceNpr: ticket.priceNpr,
    dailyCapacity: ticket.dailyCapacity ?? null,
    active: ticket.active,
  };
}

async function ownedSiteIds(ctx: Ctx, userId: number) {
  const rows = await ctx.db
    .query("operatorSites")
    .withIndex("by_user", (q) => q.eq("userId", userId))
    .collect();
  return rows.map((row) => row.siteId);
}

async function assertSiteAccess(
  ctx: Ctx,
  user: Doc<"users">,
  siteId: number,
) {
  if (user.role === "admin") return true;
  const owned = await ownedSiteIds(ctx, user.id);
  return owned.includes(siteId);
}

async function visitCounts(ctx: Ctx, siteIds: number[]) {
  if (siteIds.length === 0) {
    return { today: new Map<number, number>(), total: new Map<number, number>() };
  }
  const todayStart = startOfUtcDay();
  const all = await ctx.db.query("visits").collect();
  const today = new Map<number, number>();
  const total = new Map<number, number>();
  for (const visit of all) {
    if (!siteIds.includes(visit.siteId)) continue;
    total.set(visit.siteId, (total.get(visit.siteId) ?? 0) + 1);
    if (visit.visitedAt >= todayStart) {
      today.set(visit.siteId, (today.get(visit.siteId) ?? 0) + 1);
    }
  }
  return { today, total };
}

async function operatorSiteView(ctx: Ctx, site: Doc<"sites">) {
  const photo = await ctx.db
    .query("sitePhotos")
    .withIndex("by_site", (q) => q.eq("siteId", site.id))
    .first();
  const ticketTypes = await ctx.db
    .query("ticketTypes")
    .withIndex("by_site", (q) => q.eq("siteId", site.id))
    .collect();
  ticketTypes.sort((a, b) =>
    a.category !== b.category
      ? a.category.localeCompare(b.category)
      : a.priceNpr - b.priceNpr,
  );
  const counts = await visitCounts(ctx, [site.id]);
  return {
    id: site.id,
    name: site.name,
    nameNe: site.nameNe ?? null,
    description: site.description,
    descriptionNe: site.descriptionNe ?? null,
    address: site.address ?? null,
    heritageType: site.heritageType,
    unescoListed: site.unescoListed,
    active: site.active,
    photoUrl: photo?.url ?? null,
    visitsToday: counts.today.get(site.id) ?? 0,
    visitsTotal: counts.total.get(site.id) ?? 0,
    ticketTypes: ticketTypes.map(mapTicketType),
  };
}

export const sites = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "operator");
    if ("error" in auth) return auth.error;
    const user = auth.user;

    let rows = await ctx.db.query("sites").collect();
    if (user.role !== "admin") {
      const owned = await ownedSiteIds(ctx, user.id);
      rows = rows.filter((site) => owned.includes(site.id));
    }
    rows.sort((a, b) => a.name.localeCompare(b.name));
    return ok(await Promise.all(rows.map((site) => operatorSiteView(ctx, site))));
  },
});

export const updateSite = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "operator");
    if ("error" in auth) return auth.error;
    const user = auth.user;
    const siteId = readNumber(isRecord(args.query) ? args.query.id : undefined);
    if (!siteId) {
      return fail(404, "SITE_NOT_FOUND", "That heritage site was not found.");
    }
    if (!(await assertSiteAccess(ctx, user, siteId))) {
      return fail(403, "SITE_NOT_MANAGED", "You do not manage that site.");
    }
    const site = await ctx.db
      .query("sites")
      .withIndex("by_numeric_id", (q) => q.eq("id", siteId))
      .unique();
    if (!site) {
      return fail(404, "SITE_NOT_FOUND", "That heritage site was not found.");
    }
    const input = isRecord(args.body) ? args.body : {};
    const patch: Record<string, unknown> = {};
    for (const field of ["name", "description"] as const) {
      if (input[field] !== undefined) {
        const value = readString(input[field])?.trim();
        if (!value) return validationError(`Enter a valid ${field}.`);
        patch[field] = value;
      }
    }
    if (input.nameNe !== undefined) {
      patch.nameNe = input.nameNe === null ? undefined : readString(input.nameNe);
    }
    if (input.descriptionNe !== undefined) {
      patch.descriptionNe =
        input.descriptionNe === null ? undefined : readString(input.descriptionNe);
    }
    if (input.address !== undefined) {
      patch.address = input.address === null ? undefined : readString(input.address);
    }
    if (input.active !== undefined) {
      const active = readBoolean(input.active);
      if (active === undefined) return validationError("Choose an active state.");
      patch.active = active;
    }
    if (Object.keys(patch).length === 0) {
      return validationError("Send at least one field to update.");
    }
    await ctx.db.patch(site._id, patch);
    await writeAudit(ctx, {
      actorId: user.id,
      action: `${user.role === "admin" ? "admin" : "operator"}.site.update`,
      targetType: "site",
      targetId: site.id,
      details: { fields: Object.keys(patch) },
    });
    return ok(await operatorSiteView(ctx, (await ctx.db.get(site._id))!));
  },
});

export const ticketTypes = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "operator");
    if ("error" in auth) return auth.error;
    const siteId = readNumber(isRecord(args.query) ? args.query.id : undefined);
    if (!siteId) {
      return fail(404, "SITE_NOT_FOUND", "That heritage site was not found.");
    }
    if (!(await assertSiteAccess(ctx, auth.user, siteId))) {
      return fail(403, "SITE_NOT_MANAGED", "You do not manage that site.");
    }
    const rows = await ctx.db
      .query("ticketTypes")
      .withIndex("by_site", (q) => q.eq("siteId", siteId))
      .collect();
    rows.sort((a, b) =>
      a.category !== b.category
        ? a.category.localeCompare(b.category)
        : a.priceNpr - b.priceNpr,
    );
    return ok(rows.map(mapTicketType));
  },
});

export const createTicketType = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "operator");
    if ("error" in auth) return auth.error;
    const user = auth.user;
    const siteId = readNumber(isRecord(args.query) ? args.query.id : undefined);
    if (!siteId) {
      return fail(404, "SITE_NOT_FOUND", "That heritage site was not found.");
    }
    if (!(await assertSiteAccess(ctx, user, siteId))) {
      return fail(403, "SITE_NOT_MANAGED", "You do not manage that site.");
    }
    const input = isRecord(args.body) ? args.body : {};
    const name = readString(input.name)?.trim();
    const category = readString(input.category);
    const priceNpr = readNumber(input.priceNpr);
    if (!name || name.length < 2) {
      return validationError("Enter a ticket name.");
    }
    if (
      category !== "nepali" &&
      category !== "saarc" &&
      category !== "foreign"
    ) {
      return validationError("Choose a ticket category.");
    }
    if (priceNpr === undefined || priceNpr <= 0) {
      return validationError("Enter a valid price.");
    }
    const existing = await ctx.db
      .query("ticketTypes")
      .withIndex("by_site", (q) => q.eq("siteId", siteId))
      .collect();
    if (
      existing.some(
        (row) =>
          row.name.toLowerCase() === name.toLowerCase() &&
          row.category === category,
      )
    ) {
      return fail(
        409,
        "TICKET_TYPE_EXISTS",
        "A ticket type with that name and category already exists for this site.",
      );
    }
    const dailyCapacity = readNumber(input.dailyCapacity);
    const active = readBoolean(input.active) ?? true;
    const id = await nextId(ctx, "ticketTypes");
    await ctx.db.insert("ticketTypes", {
      id,
      siteId,
      name,
      category,
      priceNpr,
      dailyCapacity: dailyCapacity ?? undefined,
      active,
      createdAt: Date.now(),
    });
    await writeAudit(ctx, {
      actorId: user.id,
      action: `${user.role === "admin" ? "admin" : "operator"}.ticket_type.create`,
      targetType: "ticket_type",
      targetId: id,
      details: { siteId: String(siteId), category, priceNpr },
    });
    const ticket = await ctx.db
      .query("ticketTypes")
      .withIndex("by_numeric_id", (q) => q.eq("id", id))
      .unique();
    return ok(mapTicketType(ticket!), 201);
  },
});

export const updateTicketType = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "operator");
    if ("error" in auth) return auth.error;
    const user = auth.user;
    const id = readNumber(isRecord(args.query) ? args.query.id : undefined);
    if (!id) {
      return fail(404, "TICKET_TYPE_NOT_FOUND", "That ticket type was not found.");
    }
    const ticket = await ctx.db
      .query("ticketTypes")
      .withIndex("by_numeric_id", (q) => q.eq("id", id))
      .unique();
    if (!ticket) {
      return fail(404, "TICKET_TYPE_NOT_FOUND", "That ticket type was not found.");
    }
    if (!(await assertSiteAccess(ctx, user, ticket.siteId))) {
      return fail(403, "SITE_NOT_MANAGED", "You do not manage that site.");
    }
    const input = isRecord(args.body) ? args.body : {};
    const patch: Record<string, unknown> = {};
    if (input.name !== undefined) {
      const name = readString(input.name)?.trim();
      if (!name || name.length < 2) return validationError("Enter a ticket name.");
      patch.name = name;
    }
    if (input.category !== undefined) {
      const category = readString(input.category);
      if (
        category !== "nepali" &&
        category !== "saarc" &&
        category !== "foreign"
      ) {
        return validationError("Choose a ticket category.");
      }
      patch.category = category;
    }
    if (input.priceNpr !== undefined) {
      const priceNpr = readNumber(input.priceNpr);
      if (priceNpr === undefined || priceNpr <= 0) {
        return validationError("Enter a valid price.");
      }
      patch.priceNpr = priceNpr;
    }
    if (input.dailyCapacity !== undefined) {
      patch.dailyCapacity =
        input.dailyCapacity === null
          ? undefined
          : readNumber(input.dailyCapacity);
    }
    if (input.active !== undefined) {
      const active = readBoolean(input.active);
      if (active === undefined) return validationError("Choose an active state.");
      patch.active = active;
    }
    if (Object.keys(patch).length === 0) {
      return validationError("Send at least one field to update.");
    }
    const finalName = (patch.name as string | undefined) ?? ticket.name;
    const finalCategory =
      (patch.category as string | undefined) ?? ticket.category;
    const siblings = await ctx.db
      .query("ticketTypes")
      .withIndex("by_site", (q) => q.eq("siteId", ticket.siteId))
      .collect();
    if (
      siblings.some(
        (row) =>
          row.id !== ticket.id &&
          row.name.toLowerCase() === finalName.toLowerCase() &&
          row.category === finalCategory,
      )
    ) {
      return fail(
        409,
        "TICKET_TYPE_EXISTS",
        "A ticket type with that name and category already exists for this site.",
      );
    }
    await ctx.db.patch(ticket._id, patch);
    await writeAudit(ctx, {
      actorId: user.id,
      action: `${user.role === "admin" ? "admin" : "operator"}.ticket_type.update`,
      targetType: "ticket_type",
      targetId: ticket.id,
      details: { siteId: String(ticket.siteId), fields: Object.keys(patch) },
    });
    return ok(mapTicketType((await ctx.db.get(ticket._id))!));
  },
});

export const scans = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireRole(ctx, args.uid, "operator");
    if ("error" in auth) return auth.error;
    const user = auth.user;
    const query = isRecord(args.query) ? args.query : {};
    const pagination = parsePagination(query);
    const siteId = readNumber(query.siteId);

    let siteFilter: Set<number> | null = null;
    if (user.role !== "admin") {
      siteFilter = new Set(await ownedSiteIds(ctx, user.id));
    }
    if (siteId) {
      if (siteFilter && !siteFilter.has(siteId)) {
        return paged([], pagination.page, pagination.pageSize, 0);
      }
      siteFilter = new Set([siteId]);
    }

    const tickets = await ctx.db.query("tickets").collect();
    const rows = [];
    for (const ticket of tickets) {
      if (ticket.status !== "used") continue;
      const item = await ctx.db
        .query("bookingItems")
        .withIndex("by_numeric_id", (q) => q.eq("id", ticket.bookingItemId))
        .unique();
      if (!item) continue;
      const ticketType = await ctx.db
        .query("ticketTypes")
        .withIndex("by_numeric_id", (q) => q.eq("id", item.ticketTypeId))
        .unique();
      if (!ticketType) continue;
      if (siteFilter && !siteFilter.has(ticketType.siteId)) continue;
      const site = await ctx.db
        .query("sites")
        .withIndex("by_numeric_id", (q) => q.eq("id", ticketType.siteId))
        .unique();
      if (!site) continue;
      const booking = await ctx.db
        .query("bookings")
        .withIndex("by_numeric_id", (q) => q.eq("id", item.bookingId))
        .unique();
      if (!booking) continue;
      const visitor = await ctx.db
        .query("users")
        .withIndex("by_numeric_id", (q) => q.eq("id", booking.userId))
        .unique();
      const scanner = ticket.scannedBy
        ? await ctx.db
            .query("users")
            .withIndex("by_numeric_id", (q) => q.eq("id", ticket.scannedBy!))
            .unique()
        : null;
      rows.push({
        ticketId: ticket.id,
        usedAt: iso(ticket.usedAt),
        visitorName: visitor ? displayName(visitor) : "Traveller",
        siteId: site.id,
        siteName: site.name,
        siteNameNe: site.nameNe ?? null,
        ticketTypeName: ticketType.name,
        scannedByName: scanner?.name ?? null,
      });
    }
    rows.sort(
      (a, b) => Date.parse(b.usedAt ?? "") - Date.parse(a.usedAt ?? ""),
    );
    const total = rows.length;
    const page = rows.slice(
      pagination.skip,
      pagination.skip + pagination.take,
    );
    return paged(page, pagination.page, pagination.pageSize, total);
  },
});

export { assertSiteAccess };
