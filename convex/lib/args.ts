import { v } from "convex/values";

/**
 * Every HTTP-facing internal function takes the same five arguments. Keeping
 * one shape means the router can build the call in exactly one place.
 */
export const apiArgs = {
  uid: v.union(v.string(), v.null()),
  lang: v.union(v.literal("en"), v.literal("ne")),
  query: v.any(),
  body: v.any(),
  idempotencyKey: v.union(v.string(), v.null()),
};
