/**
 * Document aliases for the ported REST handlers.
 *
 * `npx convex dev` regenerates `_generated/dataModel` from `schema.ts`, so these
 * aliases resolve to the real table document types while keeping the numeric
 * legacy `id` visible to callers.
 */
import type { Doc } from "../_generated/dataModel";

export type UserDoc = Doc<"users">;
export type GemDoc = Doc<"gems">;
export type BookingDoc = Doc<"bookings">;
