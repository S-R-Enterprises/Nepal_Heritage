import { badRequest, conflict, forbidden, notFound, ok, created } from "../lib/errors";
import { requireRole } from "../lib/auth";
import { paginate, parsePagination } from "../lib/pagination";
import { iso, now, startOfUtcDay } from "../lib/time";
import { nextId } from "../lib/ids";
import { writeAudit } from "../lib/audit";
import {
  asObject,
  assertKeys,
  optBoolean,
  optInt,
  optNumber,
  optString,
  queryNumber,
  reqEnum,
  reqNumber,
  reqString,
} from "../lib/validate";
import type { MutationHandler, QueryHandler } from "./types";

const CATEGORIES = ["nepali", "saarc", "foreign"] as const;

function mapTicketType(ticket: any) {
  return {
    id: ticket.id,
    name: ticket.name,
    category: ticket.category,
    priceNpr: ticket.priceNpr,
    dailyCapacity: ticket.dailyCapacity,
    active: ticket.active,
  };
}

async function siteAccess(ctx: any, user: any, siteId: number) {
  if (user.role === "admin") return;
  const link = await ctx.db
    .query("operatorSites")
    .withIndex("by_user_site", (q: any) => q.eq("userId", user.id).eq("siteId", siteId))
    .unique();
  if (!link) throw forbidden("SITE_NOT_MANAGED", "You do not manage that site.");
}

async function visitCounts(ctx: any, siteIds: number[]) {
  const rows = await ctx.db.query("visits").collect();
  const today = startOfUtcDay();
  const todayCounts = new Map<number, number>();
  const totalCounts = new Map<number, number>();
  for (const visit of rows) {
    if (!siteIds.includes(visit.siteId)) continue;
    totalCounts.set(visit.siteId, (totalCounts.get(visit.siteId) ?? 0) + 1);
    if (visit.visitedAt >= today) {
      todayCounts.set(visit.siteId, (todayCounts.get(visit.siteId) ?? 0) + 1);
    }
  }
  return { todayCounts, totalCounts };
}

async function siteView(ctx: any, site: any) {
  const photo = await ctx.db
    .query("sitePhotos")
    .withIndex("by_site_sort", (q: any) => q.eq("siteId", site.id))
    .first();
  const tickets = await ctx.db
    .query("ticketTypes")
    .withIndex("by_site_active_category", (q: any) => q.eq("siteId", site.id))
    .collect();
  tickets.sort(
    (a: any, b: any) =>
      String(a.category).localeCompare(String(b.category)) || a.priceNpr - b.priceNpr,
  );
  const counts = await visitCounts(ctx, [site.id]);
  return {
    id: site.id,
    name: site.name,
    nameNe: site.nameNe,
    description: site.description,
    descriptionNe: site.descriptionNe,
    address: site.address,
    heritageType: site.heritageType,
    unescoListed: site.unescoListed,
    active: site.active,
    photoUrl: photo?.url ?? null,
    visitsToday: counts.todayCounts.get(site.id) ?? 0,
    visitsTotal: counts.totalCounts.get(site.id) ?? 0,
    ticketTypes: tickets.map(mapTicketType),
  };
}

/** GET /operator/sites */
export const mySites: QueryHandler = async ({ ctx, user }) => {
  const current = requireRole(user, "operator");
  let sites = await ctx.db.query("sites").collect();
  if (current.role !== "admin") {
    const links = await ctx.db
      .query("operatorSites")
      .withIndex("by_userId", (q: any) => q.eq("userId", current.id))
      .collect();
    const ids = new Set(links.map((link: any) => link.siteId));
    sites = sites.filter((site: any) => ids.has(site.id));
  }
  sites.sort((a: any, b: any) => String(a.name).localeCompare(String(b.name)));

  const data = [];
  for (const site of sites) data.push(await siteView(ctx, site));
  return ok({ data });
};

/** PATCH /operator/sites/:id */
export const updateManagedSite: MutationHandler = async ({ ctx, user, params, body }) => {
  const current = requireRole(user, "operator");
  const siteId = Number(params.id);
  const site = await ctx.db
    .query("sites")
    .withIndex("by_legacyId", (q) => q.eq("id", siteId))
    .unique();
  if (!site) throw notFound("SITE_NOT_FOUND", "That heritage site was not found.");
  await siteAccess(ctx, current, siteId);

  const input = asObject(body);
  assertKeys(input, ["name", "nameNe", "description", "descriptionNe", "address", "active"]);
  const patch: Record<string, unknown> = {};
  const name = optString(input.name, "name", 3, 160);
  if (name !== undefined) patch.name = name;
  if (input.nameNe === null) patch.nameNe = null;
  else if (input.nameNe !== undefined) patch.nameNe = reqString(input.nameNe, "nameNe", 0, 160);
  const description = optString(input.description, "description", 20, 5000);
  if (description !== undefined) patch.description = description;
  if (input.descriptionNe === null) patch.descriptionNe = null;
  else if (input.descriptionNe !== undefined) {
    patch.descriptionNe = reqString(input.descriptionNe, "descriptionNe", 0, 5000);
  }
  if (input.address === null) patch.address = null;
  else if (input.address !== undefined) patch.address = reqString(input.address, "address", 0, 255);
  const active = optBoolean(input.active, "active");
  if (active !== undefined) patch.active = active;
  if (Object.keys(patch).length === 0) {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: ["Send at least one field to update."],
      fieldErrors: {},
    });
  }

  await ctx.db.patch(site._id, patch);
  await writeAudit(ctx, {
    actorId: current.id,
    action: `${current.role === "admin" ? "admin" : "operator"}.site.update`,
    targetType: "site",
    targetId: site.id,
    details: { fields: Object.keys(patch) },
  });
  const updated = (await ctx.db.get(site._id)) ?? site;
  return ok({ data: await siteView(ctx, updated) });
};

/** GET /operator/sites/:id/ticket-types */
export const siteTicketTypes: QueryHandler = async ({ ctx, user, params }) => {
  const current = requireRole(user, "operator");
  const siteId = Number(params.id);
  await siteAccess(ctx, current, siteId);
  const tickets = await ctx.db
    .query("ticketTypes")
    .withIndex("by_site_active_category", (q) => q.eq("siteId", siteId))
    .collect();
  tickets.sort(
    (a: any, b: any) =>
      String(a.category).localeCompare(String(b.category)) || a.priceNpr - b.priceNpr,
  );
  return ok({ data: tickets.map(mapTicketType) });
};

/** POST /operator/sites/:id/ticket-types */
export const createTicketType: MutationHandler = async ({ ctx, user, params, body }) => {
  const current = requireRole(user, "operator");
  const siteId = Number(params.id);
  const site = await ctx.db
    .query("sites")
    .withIndex("by_legacyId", (q) => q.eq("id", siteId))
    .unique();
  if (!site) throw notFound("SITE_NOT_FOUND", "That heritage site was not found.");
  await siteAccess(ctx, current, siteId);

  const input = asObject(body);
  assertKeys(input, ["name", "category", "priceNpr", "dailyCapacity", "active"]);
  const name = reqString(input.name, "name", 2, 120);
  const category = reqEnum(input.category, "category", CATEGORIES);
  const priceNpr = reqNumber(input.priceNpr, "priceNpr", 0.01, 1_000_000);
  const dailyCapacity = optInt(input.dailyCapacity, "dailyCapacity", 1, 100_000) ?? null;
  const active = optBoolean(input.active, "active") ?? true;

  const all = await ctx.db
    .query("ticketTypes")
    .withIndex("by_site_active_category", (q) => q.eq("siteId", siteId))
    .collect();
  if (all.some((row: any) => row.name === name && row.category === category)) {
    throw conflict(
      "TICKET_TYPE_EXISTS",
      "A ticket type with that name and category already exists for this site.",
    );
  }

  const id = await nextId(ctx);
  await ctx.db.insert("ticketTypes", {
    id,
    siteId,
    name,
    category,
    priceNpr,
    dailyCapacity,
    active,
    createdAt: now(),
  });
  await writeAudit(ctx, {
    actorId: current.id,
    action: `${current.role === "admin" ? "admin" : "operator"}.ticket_type.create`,
    targetType: "ticket_type",
    targetId: id,
    details: { siteId, category, priceNpr },
  });
  return created({ data: { id, name, category, priceNpr, dailyCapacity, active } });
};

/** PATCH /operator/ticket-types/:id */
export const updateTicketType: MutationHandler = async ({ ctx, user, params, body }) => {
  const current = requireRole(user, "operator");
  const existing = await ctx.db
    .query("ticketTypes")
    .withIndex("by_legacyId", (q) => q.eq("id", Number(params.id)))
    .unique();
  if (!existing) throw notFound("TICKET_TYPE_NOT_FOUND", "That ticket type was not found.");
  await siteAccess(ctx, current, existing.siteId);

  const input = asObject(body);
  assertKeys(input, ["name", "category", "priceNpr", "dailyCapacity", "active"]);
  const patch: Record<string, unknown> = {};
  const name = optString(input.name, "name", 2, 120);
  if (name !== undefined) patch.name = name;
  const category = input.category === undefined ? undefined : reqEnum(input.category, "category", CATEGORIES);
  if (category !== undefined) patch.category = category;
  const priceNpr = optNumber(input.priceNpr, "priceNpr", 0.01, 1_000_000);
  if (priceNpr !== undefined) patch.priceNpr = priceNpr;
  if (input.dailyCapacity === null) patch.dailyCapacity = null;
  else {
    const capacity = optInt(input.dailyCapacity, "dailyCapacity", 1, 100_000);
    if (capacity !== undefined) patch.dailyCapacity = capacity;
  }
  const active = optBoolean(input.active, "active");
  if (active !== undefined) patch.active = active;
  if (Object.keys(patch).length === 0) {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: ["Send at least one field to update."],
      fieldErrors: {},
    });
  }

  const siblings = await ctx.db
    .query("ticketTypes")
    .withIndex("by_site_active_category", (q) => q.eq("siteId", existing.siteId))
    .collect();
  const nextName = (patch.name as string | undefined) ?? existing.name;
  const nextCategory = (patch.category as string | undefined) ?? existing.category;
  if (
    siblings.some(
      (row: any) =>
        row.id !== existing.id && row.name === nextName && row.category === nextCategory,
    )
  ) {
    throw conflict(
      "TICKET_TYPE_EXISTS",
      "A ticket type with that name and category already exists for this site.",
    );
  }

  await ctx.db.patch(existing._id, patch);
  await writeAudit(ctx, {
    actorId: current.id,
    action: `${current.role === "admin" ? "admin" : "operator"}.ticket_type.update`,
    targetType: "ticket_type",
    targetId: existing.id,
    details: { siteId: existing.siteId, fields: Object.keys(patch) },
  });
  const updated = (await ctx.db.get(existing._id)) ?? existing;
  return ok({ data: mapTicketType(updated) });
};

/** GET /operator/scans */
export const operatorScans: QueryHandler = async ({ ctx, user, query }) => {
  const current = requireRole(user, "operator");
  const pagination = parsePagination(query);
  const siteId = queryNumber(query.siteId);

  let managedIds: Set<number> | null = null;
  if (current.role !== "admin") {
    const links = await ctx.db
      .query("operatorSites")
      .withIndex("by_userId", (q: any) => q.eq("userId", current.id))
      .collect();
    managedIds = new Set(links.map((link: any) => link.siteId));
  }

  const tickets = await ctx.db.query("tickets").collect();
  const rows = [];
  for (const ticket of tickets) {
    if (ticket.status !== "used") continue;
    const item = await ctx.db
      .query("bookingItems")
      .withIndex("by_legacyId", (q: any) => q.eq("id", ticket.bookingItemId))
      .unique();
    if (!item) continue;
    const ticketType = await ctx.db
      .query("ticketTypes")
      .withIndex("by_legacyId", (q: any) => q.eq("id", item.ticketTypeId))
      .unique();
    const site = ticketType
      ? await ctx.db
          .query("sites")
          .withIndex("by_legacyId", (q: any) => q.eq("id", ticketType.siteId))
          .unique()
      : null;
    if (!site) continue;
    if (managedIds && !managedIds.has(site.id)) continue;
    if (siteId !== undefined && site.id !== siteId) continue;

    const booking = await ctx.db
      .query("bookings")
      .withIndex("by_legacyId", (q: any) => q.eq("id", item.bookingId))
      .unique();
    const visitor = booking
      ? await ctx.db
          .query("users")
          .withIndex("by_legacyId", (q: any) => q.eq("id", booking.userId))
          .unique()
      : null;
    const scanner = ticket.scannedBy
      ? await ctx.db
          .query("users")
          .withIndex("by_legacyId", (q: any) => q.eq("id", ticket.scannedBy))
          .unique()
      : null;

    rows.push({
      ticketId: ticket.id,
      usedAt: iso(ticket.usedAt),
      visitorName: visitor?.nickname ?? visitor?.name ?? "",
      siteId: site.id,
      siteName: site.name,
      siteNameNe: site.nameNe,
      ticketTypeName: ticketType?.name ?? "",
      scannedByName: scanner?.name ?? null,
    });
  }

  rows.sort((a, b) => String(b.usedAt).localeCompare(String(a.usedAt)));
  const page = rows.slice(pagination.skip, pagination.skip + pagination.take);
  return ok(paginate(page, { ...pagination, skip: 0 }, rows.length));
};
