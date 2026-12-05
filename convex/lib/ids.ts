import type { MutationCtx } from "../_generated/server";

const COUNTER_KEY = "global";

/**
 * Returns the next legacy numeric id. All tables share one sequence so ids stay
 * unique across the API surface, matching the old Postgres BIGINT identity
 * behaviour closely enough for URLs and foreign keys.
 *
 * Only call this from a mutation; Convex serialises writes to the counter row.
 */
export async function nextId(ctx: MutationCtx): Promise<number> {
  const row = await ctx.db
    .query("counters")
    .withIndex("by_key", (q) => q.eq("key", COUNTER_KEY))
    .unique();
  const value = (row?.value ?? 0) + 1;
  if (row) {
    await ctx.db.patch(row._id, { value });
  } else {
    await ctx.db.insert("counters", { key: COUNTER_KEY, value });
  }
  return value;
}
