/**
 * The public REST surface. Paths are relative to `/api/v1`, exactly like the
 * Express server, so the Flutter client only needs a new API base URL.
 *
 * `kind` decides how the HTTP action executes the route:
 *   query    -> internal query (read-only)
 *   mutation -> internal mutation (all writes)
 *   gateway  -> Node action that talks to eSewa/Khalti and then mutates state
 */

export type HttpMethod = "GET" | "POST" | "PATCH" | "PUT" | "DELETE";
export type RouteKind = "query" | "mutation" | "gateway";

export interface RouteDef {
  method: HttpMethod;
  path: string;
  key: string;
  kind: RouteKind;
  public: boolean;
}

function route(
  method: HttpMethod,
  path: string,
  kind: RouteKind,
  isPublic = false,
): RouteDef {
  return { method, path, kind, public: isPublic, key: `${method} ${path}` };
}

export const ROUTES: RouteDef[] = [
  // Health and auth
  route("GET", "/health", "query", true),
  route("POST", "/auth/sync", "mutation", true),

  // Public payment endpoints (webhooks/pages carry their own signatures).
  route("GET", "/payments/config", "query", true),
  route("POST", "/payments/:gateway/webhook", "gateway", true),
  route("GET", "/payments/:gateway/checkout/:paymentId", "gateway", true),
  route("GET", "/payments/:gateway/return", "gateway", true),

  // Account
  route("GET", "/me", "query"),
  route("PATCH", "/me", "mutation"),
  route("DELETE", "/me", "mutation"),
  route("GET", "/me/export", "query"),
  route("POST", "/me/device-tokens", "mutation"),

  // Discovery
  route("GET", "/home", "query"),
  route("GET", "/search", "query"),
  route("GET", "/sites", "query"),
  route("GET", "/sites/:id", "query"),
  route("GET", "/sites/:id/ticket-types", "query"),
  route("GET", "/sites/:id/hotels", "query"),
  route("GET", "/routes", "query"),
  route("GET", "/routes/:id", "query"),
  route("GET", "/events", "query"),
  route("GET", "/events/:id", "query"),

  // Gems (specific paths before /gems/:id)
  route("GET", "/gems", "query"),
  route("POST", "/gems/uploads", "mutation"),
  route("GET", "/gems/mine", "query"),
  route("GET", "/gems/:id", "query"),
  route("DELETE", "/gems/:id", "mutation"),
  route("POST", "/gems", "mutation"),
  route("GET", "/me/gems", "query"),

  // Progress
  route("GET", "/me/progress", "query"),
  route("GET", "/leaderboard", "query"),
  route("GET", "/levels", "query"),

  // Social
  route("GET", "/friends", "query"),
  route("POST", "/friends/requests", "mutation"),
  route("POST", "/friends/requests/:id/accept", "mutation"),
  route("POST", "/friends/requests/:id/decline", "mutation"),
  route("DELETE", "/friends/:id", "mutation"),
  route("GET", "/conversations", "query"),
  route("POST", "/conversations", "mutation"),
  route("GET", "/conversations/:id/messages", "query"),
  route("POST", "/conversations/:id/messages", "mutation"),
  route("POST", "/conversations/:id/read", "mutation"),

  // Bookings
  route("POST", "/bookings", "mutation"),
  route("GET", "/me/bookings", "query"),
  route("GET", "/bookings/:id", "query"),
  route("POST", "/bookings/:id/cancel", "mutation"),

  // Payments (signed in)
  route("POST", "/payments/:gateway/initiate", "gateway"),
  route("POST", "/payments/:gateway/confirm", "gateway"),
  route("POST", "/payments/esewa/cancel", "gateway"),

  // Tickets
  route("GET", "/tickets/:id", "query"),
  route("POST", "/tickets/scan", "mutation"),

  // Operator
  route("GET", "/operator/sites", "query"),
  route("PATCH", "/operator/sites/:id", "mutation"),
  route("GET", "/operator/sites/:id/ticket-types", "query"),
  route("POST", "/operator/sites/:id/ticket-types", "mutation"),
  route("PATCH", "/operator/ticket-types/:id", "mutation"),
  route("GET", "/operator/scans", "query"),

  // Admin
  route("GET", "/admin/summary", "query"),
  route("GET", "/admin/gems", "query"),
  route("PATCH", "/admin/gems/:id", "mutation"),
  route("GET", "/admin/bookings", "query"),
  route("POST", "/admin/bookings/:id/refund", "gateway"),
  route("GET", "/admin/users", "query"),
  route("PATCH", "/admin/users/:id/role", "mutation"),
  route("GET", "/admin/hotels", "query"),
  route("PATCH", "/admin/hotels/:id/verify", "mutation"),
  route("GET", "/admin/sites", "query"),
  route("PATCH", "/admin/sites/:id/photos", "mutation"),
  route("GET", "/admin/events", "query"),
  route("PATCH", "/admin/events/:id", "mutation"),
  route("GET", "/admin/audit-logs", "query"),

  // Direct upload slot helper (legacy S3 contract, backed by Convex storage).
  route("POST", "/uploads", "mutation"),
];

export interface RouteMatch {
  def: RouteDef;
  params: Record<string, string>;
}

function segments(path: string): string[] {
  return path.split("/").filter((part) => part.length > 0);
}

export function matchRoute(method: string, pathname: string): RouteMatch | null {
  const actual = segments(pathname);
  for (const def of ROUTES) {
    if (def.method !== method) continue;
    const expected = segments(def.path);
    if (expected.length !== actual.length) continue;

    const params: Record<string, string> = {};
    let matched = true;
    for (let i = 0; i < expected.length; i += 1) {
      const part = expected[i];
      if (part.startsWith(":")) {
        params[part.slice(1)] = decodeURIComponent(actual[i]);
      } else if (part !== actual[i]) {
        matched = false;
        break;
      }
    }
    if (matched) return { def, params };
  }
  return null;
}

export const ALLOWED_METHODS = "GET, POST, PATCH, PUT, DELETE, OPTIONS";
export const ALLOWED_HEADERS =
  "Authorization, Content-Type, Accept-Language, Idempotency-Key";
