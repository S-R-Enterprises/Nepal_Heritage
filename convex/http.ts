import { httpRouter } from "convex/server";
import type { FunctionReference } from "convex/server";
import { httpAction } from "./_generated/server";
import type { ActionCtx } from "./_generated/server";
import { internal } from "./_generated/api";
import { errorFromAction, errorResult, type RestResult } from "./lib/errors";
import { ALLOWED_HEADERS, ALLOWED_METHODS, matchRoute } from "./rest/routes";
import { handleGatewayRequest } from "./rest/payments";
import type { GatewayRequest, RestIdentity } from "./rest/types";

/**
 * The whole Express API now lives behind this one HTTP router. The Flutter app
 * keeps calling `/api/v1/...`; only the origin changes to the Convex site URL.
 */

const API_PREFIX = "/api/v1";

const ALLOWED_TYPES = new Set(["image/jpeg", "image/png", "image/webp"]);
const MAX_BYTES = 8 * 1024 * 1024;

// `npx convex dev` regenerates `_generated/api` with the real module keys. The
// structural cast keeps this file type-checking before the first codegen run.
type RestQueryReference = FunctionReference<"query", "internal", any, any>;
type RestMutationReference = FunctionReference<"mutation", "internal", any, any>;

const internalApi = internal as unknown as {
  rest: {
    dispatch: {
      restQuery: RestQueryReference;
      restMutation: RestMutationReference;
    };
  };
};

function corsHeaders(): Record<string, string> {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": ALLOWED_METHODS,
    "Access-Control-Allow-Headers": ALLOWED_HEADERS,
    "Access-Control-Max-Age": "86400",
  };
}

function response(
  body: unknown,
  status = 200,
  contentType = "application/json; charset=utf-8",
  extra: Record<string, string> = {},
): Response {
  const headers = new Headers(corsHeaders());
  headers.set("Content-Type", contentType);
  for (const [key, value] of Object.entries(extra)) headers.set(key, value);
  if (status === 204 || body === null || body === undefined) {
    return new Response(null, { status, headers });
  }
  if (contentType.startsWith("text/html") && typeof body === "string") {
    return new Response(body, { status, headers });
  }
  return new Response(JSON.stringify(body), { status, headers });
}

function restResponse(result: RestResult): Response {
  return response(
    result.body,
    result.status,
    result.contentType ?? "application/json; charset=utf-8",
    result.headers ?? {},
  );
}

function preflight(): Response {
  return new Response(null, { status: 204, headers: new Headers(corsHeaders()) });
}

function readIdentity(identity: unknown): RestIdentity | null {
  if (!identity || typeof identity !== "object") return null;
  const value = identity as {
    subject?: string;
    email?: string | null;
    name?: string | null;
    emailVerified?: boolean;
  };
  if (!value.subject) return null;
  return {
    uid: value.subject,
    email: value.email ?? null,
    name: value.name ?? null,
    emailVerified: value.emailVerified === true,
  };
}

function headerMap(request: Request): Record<string, string> {
  const headers: Record<string, string> = {};
  request.headers.forEach((value, key) => {
    headers[key.toLowerCase()] = value;
  });
  return headers;
}

async function readBody(
  request: Request,
): Promise<{ body: unknown; rawBody: string | null }> {
  const method = request.method.toUpperCase();
  if (method === "GET" || method === "HEAD" || method === "OPTIONS") {
    return { body: null, rawBody: null };
  }

  const text = await request.text();
  if (!text) return { body: null, rawBody: "" };

  const contentType = (request.headers.get("content-type") ?? "").toLowerCase();
  if (contentType.includes("application/x-www-form-urlencoded")) {
    const payload: Record<string, string> = {};
    new URLSearchParams(text).forEach((value, key) => {
      payload[key] = value;
    });
    return { body: payload, rawBody: text };
  }

  try {
    return { body: JSON.parse(text), rawBody: text };
  } catch {
    return { body: text, rawBody: text };
  }
}

async function readIdentitySafely(ctx: ActionCtx): Promise<RestIdentity | null> {
  try {
    return readIdentity(await ctx.auth.getUserIdentity());
  } catch {
    return null;
  }
}

async function restApi(ctx: ActionCtx, request: Request): Promise<Response> {
  if (request.method.toUpperCase() === "OPTIONS") return preflight();

  const url = new URL(request.url);
  if (!url.pathname.startsWith(`${API_PREFIX}/`)) {
    return response({ error: { code: "NOT_FOUND", message: "Route not found." } }, 404);
  }

  const relativePath = url.pathname.slice(API_PREFIX.length);
  const match = matchRoute(request.method.toUpperCase(), relativePath);
  if (!match) {
    return response({ error: { code: "NOT_FOUND", message: "Route not found." } }, 404);
  }

  const identity = await readIdentitySafely(ctx);
  if (!match.def.public && !identity) {
    return response(
      { error: { code: "UNAUTHENTICATED", message: "Sign in to continue." } },
      401,
    );
  }

  const query: Record<string, string> = {};
  url.searchParams.forEach((value, key) => {
    query[key] = value;
  });

  const headers = headerMap(request);
  const { body, rawBody } = await readBody(request);

  const payload = {
    key: match.def.key,
    identity,
    params: match.params,
    query,
    headers,
    body,
    rawBody,
  };

  try {
    // Gateway POSTs need to make outbound HTTP calls, so they run in the
    // action itself. Gateway GETs are just signed/DB-backed HTML pages.
    if (match.def.kind === "gateway" && request.method.toUpperCase() === "POST") {
      const gatewayRequest: GatewayRequest = {
        key: match.def.key,
        uid: identity?.uid ?? null,
        params: match.params,
        query,
        headers,
        body,
        rawBody,
      };
      return restResponse(await handleGatewayRequest(ctx, gatewayRequest));
    }
    const result =
      match.def.kind === "query" || match.def.kind === "gateway"
        ? await ctx.runQuery(internalApi.rest.dispatch.restQuery, payload as never)
        : await ctx.runMutation(internalApi.rest.dispatch.restMutation, payload as never);
    return restResponse(result as RestResult);
  } catch (error) {
    return restResponse(errorResult(errorFromAction(error)));
  }
}

const router = httpRouter();
for (const method of ["GET", "POST", "PATCH", "PUT", "DELETE", "OPTIONS"] as const) {
  router.route({
    pathPrefix: `${API_PREFIX}/`,
    method,
    handler: httpAction(restApi),
  });
}

/** A plain health endpoint for load balancers and uptime checks. */
router.route({
  path: "/health",
  method: "GET",
  handler: httpAction(async () => response({ status: "ok" })),
});

/** Index page so hitting the deployment root is not a bare 404. */
router.route({
  path: "/",
  method: "GET",
  handler: httpAction(async () =>
    response({
      service: "nepal-heritage-api",
      api: API_PREFIX,
      health: `${API_PREFIX}/health`,
    }),
  ),
});

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "Content-Type": "application/json",
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type, Authorization",
      "Access-Control-Max-Age": "86400",
    },
  });
}

/**
 * POST https://grateful-opossum-376.ap-southeast-2.convex.site/upload
 *
 * Headers:
 *   Authorization: Bearer <Firebase ID token>
 *   Content-Type: image/jpeg | image/png | image/webp
 * Body: raw image bytes
 *
 * Returns { storageId, url, contentType, size }. The URL is HTTPS and can be
 * stored directly in `gemPhotos.url` or `sitePhotos.url`.
 */
const uploadImage = httpAction(async (ctx, request) => {
  const authorization = request.headers.get("Authorization") ?? "";
  const token = authorization.startsWith("Bearer ")
    ? authorization.slice("Bearer ".length).trim()
    : "";

  if (!token) {
    return json({ error: "Missing Firebase ID token." }, 401);
  }

  const identity = await ctx.auth.getUserIdentity();
  if (!identity) {
    return json({ error: "Invalid or expired Firebase ID token." }, 401);
  }

  const contentType = (request.headers.get("Content-Type") ?? "")
    .split(";")[0]
    .trim()
    .toLowerCase();
  if (!ALLOWED_TYPES.has(contentType)) {
    return json({ error: "Unsupported image type." }, 400);
  }

  const blob = await request.blob();
  if (blob.size === 0) {
    return json({ error: "Empty image." }, 400);
  }
  if (blob.size > MAX_BYTES) {
    return json({ error: "Image is larger than 8 MB." }, 413);
  }

  const storageId = await ctx.storage.store(blob);
  const url = await ctx.storage.getUrl(storageId);
  if (!url) {
    return json({ error: "Could not create a public image URL." }, 500);
  }

  return json({
    storageId,
    url,
    contentType,
    size: blob.size,
    uploadedBy: identity.subject,
  });
});

const uploadPreflight = httpAction(async () => {
  return new Response(null, {
    status: 204,
    headers: new Headers({
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type, Authorization",
      "Access-Control-Max-Age": "86400",
    }),
  });
});

router.route({ path: "/upload", method: "POST", handler: uploadImage });
router.route({ path: "/upload", method: "OPTIONS", handler: uploadPreflight });

export default router;
