import type { MutationCtx } from "../_generated/server";

/** Mirrors Prisma's autoincrement ids so the Flutter models stay unchanged. */
export async function nextId(ctx: MutationCtx, table: string): Promise<number> {
  const row = await ctx.db
    .query("counters")
    .withIndex("by_name", (q) => q.eq("name", table))
    .unique();
  if (!row) {
    await ctx.db.insert("counters", { name: table, value: 1 });
    return 1;
  }
  const value = row.value + 1;
  await ctx.db.patch(row._id, { value });
  return value;
}

export async function setCounter(
  ctx: MutationCtx,
  table: string,
  value: number,
): Promise<void> {
  const row = await ctx.db
    .query("counters")
    .withIndex("by_name", (q) => q.eq("name", table))
    .unique();
  if (row) {
    await ctx.db.patch(row._id, { value });
  } else {
    await ctx.db.insert("counters", { name: table, value });
  }
}
