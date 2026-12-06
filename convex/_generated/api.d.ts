/* eslint-disable */
/**
 * Generated `api` utility.
 *
 * THIS CODE IS AUTOMATICALLY GENERATED.
 *
 * To regenerate, run `npx convex dev`.
 * @module
 */

import type * as api_admin from "../api/admin.js";
import type * as api_auth from "../api/auth.js";
import type * as api_bookings from "../api/bookings.js";
import type * as api_events from "../api/events.js";
import type * as api_gems from "../api/gems.js";
import type * as api_health from "../api/health.js";
import type * as api_home from "../api/home.js";
import type * as api_notifications from "../api/notifications.js";
import type * as api_operator from "../api/operator.js";
import type * as api_payments from "../api/payments.js";
import type * as api_progress from "../api/progress.js";
import type * as api_search from "../api/search.js";
import type * as api_sites from "../api/sites.js";
import type * as api_social from "../api/social.js";
import type * as api_tickets from "../api/tickets.js";
import type * as api_treks from "../api/treks.js";
import type * as crons from "../crons.js";
import type * as http from "../http.js";
import type * as lib_api from "../lib/api.js";
import type * as lib_args from "../lib/args.js";
import type * as lib_audit from "../lib/audit.js";
import type * as lib_auth from "../lib/auth.js";
import type * as lib_bookingView from "../lib/bookingView.js";
import type * as lib_constants from "../lib/constants.js";
import type * as lib_heritageImages from "../lib/heritageImages.js";
import type * as lib_i18n from "../lib/i18n.js";
import type * as lib_ids from "../lib/ids.js";
import type * as lib_notifications from "../lib/notifications.js";
import type * as lib_paymentConfig from "../lib/paymentConfig.js";
import type * as lib_payments from "../lib/payments.js";
import type * as lib_time from "../lib/time.js";
import type * as lib_xp from "../lib/xp.js";
import type * as seed from "../seed.js";

import type {
  ApiFromModules,
  FilterApi,
  FunctionReference,
} from "convex/server";

declare const fullApi: ApiFromModules<{
  "api/admin": typeof api_admin;
  "api/auth": typeof api_auth;
  "api/bookings": typeof api_bookings;
  "api/events": typeof api_events;
  "api/gems": typeof api_gems;
  "api/health": typeof api_health;
  "api/home": typeof api_home;
  "api/notifications": typeof api_notifications;
  "api/operator": typeof api_operator;
  "api/payments": typeof api_payments;
  "api/progress": typeof api_progress;
  "api/search": typeof api_search;
  "api/sites": typeof api_sites;
  "api/social": typeof api_social;
  "api/tickets": typeof api_tickets;
  "api/treks": typeof api_treks;
  crons: typeof crons;
  http: typeof http;
  "lib/api": typeof lib_api;
  "lib/args": typeof lib_args;
  "lib/audit": typeof lib_audit;
  "lib/auth": typeof lib_auth;
  "lib/bookingView": typeof lib_bookingView;
  "lib/constants": typeof lib_constants;
  "lib/heritageImages": typeof lib_heritageImages;
  "lib/i18n": typeof lib_i18n;
  "lib/ids": typeof lib_ids;
  "lib/notifications": typeof lib_notifications;
  "lib/paymentConfig": typeof lib_paymentConfig;
  "lib/payments": typeof lib_payments;
  "lib/time": typeof lib_time;
  "lib/xp": typeof lib_xp;
  seed: typeof seed;
}>;

/**
 * A utility for referencing Convex functions in your app's public API.
 *
 * Usage:
 * ```js
 * const myFunctionReference = api.myModule.myFunction;
 * ```
 */
export declare const api: FilterApi<
  typeof fullApi,
  FunctionReference<any, "public">
>;

/**
 * A utility for referencing Convex functions in your app's internal API.
 *
 * Usage:
 * ```js
 * const myFunctionReference = internal.myModule.myFunction;
 * ```
 */
export declare const internal: FilterApi<
  typeof fullApi,
  FunctionReference<any, "internal">
>;

export declare const components: {};
