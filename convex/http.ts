import { httpRouter } from "convex/server";
import { httpAction } from "./_generated/server";

const ALLOWED_TYPES = new Set(["image/jpeg", "image/png", "image/webp"]);
const MAX_BYTES = 8 * 1024 * 1024;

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
 * POST https://grateful-opossum-376.convex.site/upload
 *
 * Headers:
 *   Authorization: Bearer <Firebase ID token>
 *   Content-Type: image/jpeg | image/png | image/webp
 * Body: raw image bytes
 *
 * Returns { storageId, url, contentType, size }. The URL is HTTPS and can be
 * stored directly in site_photos.url or gem_photos.url in Postgres/MySQL.
 */
export const uploadImage = httpAction(async (ctx, request) => {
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

export const uploadPreflight = httpAction(async (_ctx, request) => {
  const headers = request.headers;
  if (
    headers.get("Origin") !== null &&
    headers.get("Access-Control-Request-Method") !== null &&
    headers.get("Access-Control-Request-Headers") !== null
  ) {
    return new Response(null, {
      headers: new Headers({
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Access-Control-Allow-Headers": "Content-Type, Authorization",
        "Access-Control-Max-Age": "86400",
      }),
    });
  }
  return new Response(null, { status: 204 });
});

const http = httpRouter();

http.route({ path: "/upload", method: "POST", handler: uploadImage });
http.route({ path: "/upload", method: "OPTIONS", handler: uploadPreflight });

export default http;
