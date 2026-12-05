/**
 * Bridges the HTTP action to the database handlers.
 *
 * HTTP actions cannot touch the database directly, so every request is handed
 * to one of these internal functions. Queries and mutations resolve the route
 * key from `routes.ts`, load the signed-in user, and invoke the matching
 * handler. Errors are re-thrown as `ConvexError` so the action can rebuild the
 * original status code after the transaction has rolled back.
 */

import { v } from "convex/values";
import { internalMutation, internalQuery } from "../_generated/server";
import type { MutationCtx, QueryCtx } from "../_generated/server";
import { userByUid } from "../lib/auth";
import { convexApiError, notFound } from "../lib/errors";
import type { RestIdentity } from "./types";
import type { MutationHandler, QueryHandler } from "./types";

import * as auth from "./auth";
import * as users from "./users";
import * as reads from "./reads";
import * as gems from "./gems";
import * as bookings from "./bookings";
import * as payments from "./payments";
import * as tickets from "./tickets";
import * as social from "./social";
import * as operator from "./operator";
import * as admin from "./admin";
import * as uploads from "./uploads";

const identityValidator = v.union(
  v.object({
    uid: v.string(),
    email: v.union(v.string(), v.null()),
    name: v.union(v.string(), v.null()),
    emailVerified: v.boolean(),
  }),
  v.null(),
);

const dispatchArgs = {
  key: v.string(),
  identity: identityValidator,
  params: v.any(),
  query: v.any(),
  headers: v.any(),
  body: v.any(),
  rawBody: v.union(v.string(), v.null()),
};

interface DispatchArgs {
  key: string;
  identity: RestIdentity | null;
  params: Record<string, string> | null;
  query: Record<string, string> | null;
  headers: Record<string, string> | null;
  body: unknown;
  rawBody: string | null;
}

const QUERY_HANDLERS: Record<string, QueryHandler> = {
  "GET /health": reads.health,

  "GET /payments/config": payments.paymentConfigRoute,
  "GET /payments/:gateway/return": payments.gatewayReturnRoute,
  "GET /payments/:gateway/checkout/:paymentId": payments.esewaCheckoutPageRoute,

  "GET /me": users.me,
  "GET /me/export": users.exportMe,

  "GET /home": reads.home,
  "GET /search": reads.search,
  "GET /sites": reads.listSites,
  "GET /sites/:id": reads.siteDetail,
  "GET /sites/:id/ticket-types": reads.siteTicketTypes,
  "GET /sites/:id/hotels": reads.siteHotels,
  "GET /routes": reads.listRoutes,
  "GET /routes/:id": reads.routeDetail,
  "GET /events": reads.listEvents,
  "GET /events/:id": reads.eventDetail,

  "GET /gems": gems.listGems,
  "GET /gems/mine": gems.myGems,
  "GET /gems/:id": gems.gemDetail,
  "GET /me/gems": gems.mySavedGems,

  "GET /me/progress": reads.myProgress,
  "GET /leaderboard": reads.leaderboard,
  "GET /levels": reads.levels,

  "GET /friends": social.friends,
  "GET /conversations": social.conversations,
  "GET /conversations/:id/messages": social.messages,

  "GET /me/bookings": bookings.myBookings,
  "GET /bookings/:id": bookings.bookingDetail,

  "GET /tickets/:id": tickets.ticketDetail,

  "GET /operator/sites": operator.mySites,
  "GET /operator/sites/:id/ticket-types": operator.siteTicketTypes,
  "GET /operator/scans": operator.operatorScans,

  "GET /admin/summary": admin.adminSummary,
  "GET /admin/gems": admin.adminGems,
  "GET /admin/bookings": admin.adminBookings,
  "GET /admin/users": admin.adminUsers,
  "GET /admin/hotels": admin.adminHotels,
  "GET /admin/sites": admin.adminSites,
  "GET /admin/events": admin.adminEvents,
  "GET /admin/audit-logs": admin.adminAuditLogs,
};

const MUTATION_HANDLERS: Record<string, MutationHandler> = {
  "POST /auth/sync": auth.sync,
  "POST /me/device-tokens": auth.addDeviceToken,

  "PATCH /me": users.patchMe,
  "DELETE /me": users.removeMe,

  "POST /gems/uploads": gems.gemUploadSlot,
  "POST /gems": gems.createGem,
  "DELETE /gems/:id": gems.deleteGem,

  "POST /friends/requests": social.addFriend,
  "POST /friends/requests/:id/accept": social.acceptFriendRequest,
  "POST /friends/requests/:id/decline": social.declineFriendRequest,
  "DELETE /friends/:id": social.removeFriend,
  "POST /conversations": social.createConversation,
  "POST /conversations/:id/messages": social.sendMessage,
  "POST /conversations/:id/read": social.markRead,

  "POST /bookings": bookings.createBooking,
  "POST /bookings/:id/cancel": bookings.cancelBooking,

  "POST /tickets/scan": tickets.scanTicket,

  "PATCH /operator/sites/:id": operator.updateManagedSite,
  "POST /operator/sites/:id/ticket-types": operator.createTicketType,
  "PATCH /operator/ticket-types/:id": operator.updateTicketType,

  "PATCH /admin/gems/:id": admin.reviewGem,
  "PATCH /admin/users/:id/role": admin.assignUserRole,
  "PATCH /admin/hotels/:id/verify": admin.verifyHotel,
  "PATCH /admin/sites/:id/photos": admin.replaceSitePhotos,
  "PATCH /admin/events/:id": admin.updateAdminEvent,

  "POST /uploads": uploads.createUploadUrl,
};

async function invoke<C extends QueryCtx | MutationCtx>(
  ctx: C,
  args: DispatchArgs,
  handler: QueryHandler | MutationHandler,
) {
  const identity = args.identity;
  const uid = identity?.uid ?? null;
  const user = await userByUid(ctx, uid);
  try {
    return await (handler as (input: unknown) => Promise<unknown>)({
      ctx,
      user,
      uid,
      identity,
      params: args.params ?? {},
      query: args.query ?? {},
      headers: args.headers ?? {},
      body: args.body ?? null,
      rawBody: args.rawBody,
    });
  } catch (error) {
    throw convexApiError(error);
  }
}

export const restQuery = internalQuery({
  args: dispatchArgs,
  handler: async (ctx, args) => {
    const handler = QUERY_HANDLERS[args.key];
    if (!handler) throw convexApiError(notFound("NOT_FOUND", "Route not found."));
    return await invoke(ctx, args as DispatchArgs, handler);
  },
});

export const restMutation = internalMutation({
  args: dispatchArgs,
  handler: async (ctx, args) => {
    const handler = MUTATION_HANDLERS[args.key];
    if (!handler) throw convexApiError(notFound("NOT_FOUND", "Route not found."));
    return await invoke(ctx, args as DispatchArgs, handler);
  },
});
