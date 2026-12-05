import { v } from "convex/values";
import { internal } from "../_generated/api";
import {
  internalAction,
  internalMutation,
  internalQuery,
} from "../_generated/server";
import type { Doc } from "../_generated/dataModel";
import { apiArgs } from "../lib/args";
import { isRecord, raw, readNumber } from "../lib/api";
import { requireUser } from "../lib/auth";
import { iso } from "../lib/time";

const MAX_FEED = 60;

function mapNotification(row: Doc<"notifications">) {
  return {
    id: row.id,
    type: row.type,
    title: row.title,
    body: row.body,
    route: row.route ?? null,
    data: row.data ?? null,
    readAt: row.readAt ? iso(row.readAt) : null,
    createdAt: iso(row.createdAt),
  };
}

export const list = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const rows = await ctx.db
      .query("notifications")
      .withIndex("by_user_created", (q) => q.eq("userId", auth.user.id))
      .order("desc")
      .take(MAX_FEED);
    const unreadCount = (
      await ctx.db
        .query("notifications")
        .withIndex("by_user_created", (q) => q.eq("userId", auth.user.id))
        .collect()
    ).filter((row) => row.readAt === undefined).length;
    return raw({
      items: rows.map(mapNotification),
      unreadCount,
    });
  },
});

export const markRead = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const input = isRecord(args.body) ? args.body : {};
    const query = isRecord(args.query) ? args.query : {};
    const targetId = readNumber(input.id) ?? readNumber(query.id);
    const now = Date.now();

    if (targetId) {
      const row = await ctx.db
        .query("notifications")
        .withIndex("by_numeric_id", (q) => q.eq("id", targetId))
        .unique();
      if (!row || row.userId !== auth.user.id) {
        return raw({ ok: true });
      }
      if (!row.readAt) {
        await ctx.db.patch(row._id, { readAt: now });
      }
      return raw({ ok: true });
    }

    const rows = await ctx.db
      .query("notifications")
      .withIndex("by_user_created", (q) => q.eq("userId", auth.user.id))
      .collect();
    for (const row of rows) {
      if (!row.readAt) await ctx.db.patch(row._id, { readAt: now });
    }
    return raw({ ok: true });
  },
});

export const tokensForUser = internalQuery({
  args: { userId: v.number() },
  handler: async (ctx, args) => {
    const rows = await ctx.db
      .query("deviceTokens")
      .withIndex("by_user", (q) => q.eq("userId", args.userId))
      .collect();
    return rows.map((row) => row.fcmToken);
  },
});

export const removeToken = internalMutation({
  args: { fcmToken: v.string() },
  handler: async (ctx, args) => {
    const row = await ctx.db
      .query("deviceTokens")
      .withIndex("by_token", (q) => q.eq("fcmToken", args.fcmToken))
      .unique();
    if (row) await ctx.db.delete(row._id);
    return raw({ ok: true });
  },
});

// ---------------------------------------------------------------------------
// FCM HTTP v1 push
// ---------------------------------------------------------------------------

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

let cachedAccessToken: { value: string; expiresAt: number } | null = null;

function serviceAccount(): ServiceAccount | null {
  const direct = process.env.FIREBASE_SERVICE_ACCOUNT;
  const encoded = process.env.FIREBASE_SERVICE_ACCOUNT_BASE64;
  let json = direct;
  if (!json && encoded) {
    try {
      const bytes = base64Decode(encoded);
      json = "";
      for (const byte of bytes) json += String.fromCharCode(byte);
    } catch {
      return null;
    }
  }
  if (!json) return null;
  try {
    const parsed = JSON.parse(json) as Partial<ServiceAccount>;
    if (!parsed.project_id || !parsed.client_email || !parsed.private_key) {
      return null;
    }
    return parsed as ServiceAccount;
  } catch {
    return null;
  }
}

const BASE64_CHARS =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

/** Minimal base64 helpers so this file does not depend on atob/btoa. */
function base64Encode(bytes: Uint8Array): string {
  let out = "";
  for (let index = 0; index < bytes.length; index += 3) {
    const b0 = bytes[index];
    const b1 = index + 1 < bytes.length ? bytes[index + 1] : 0;
    const b2 = index + 2 < bytes.length ? bytes[index + 2] : 0;
    const triple = (b0 << 16) | (b1 << 8) | b2;
    out += BASE64_CHARS[(triple >> 18) & 63];
    out += BASE64_CHARS[(triple >> 12) & 63];
    out +=
      index + 1 < bytes.length ? BASE64_CHARS[(triple >> 6) & 63] : "=";
    out += index + 2 < bytes.length ? BASE64_CHARS[triple & 63] : "=";
  }
  return out;
}

function base64Decode(input: string): Uint8Array {
  const clean = input.replace(/[^A-Za-z0-9+/]/g, "");
  const output: number[] = [];
  let buffer = 0;
  let bits = 0;
  for (const char of clean) {
    const value = BASE64_CHARS.indexOf(char);
    if (value < 0) continue;
    buffer = (buffer << 6) | value;
    bits += 6;
    if (bits >= 8) {
      bits -= 8;
      output.push((buffer >> bits) & 0xff);
    }
  }
  return new Uint8Array(output);
}

function base64Url(bytes: Uint8Array): string {
  return base64Encode(bytes)
    .replace(/\+/g, "-")
    .replace(/\//g, "_")
    .replace(/=+$/, "");
}

/** JWT headers and claims are ASCII, so a byte-per-char copy is enough. */
function asciiBytes(text: string): Uint8Array {
  const bytes = new Uint8Array(text.length);
  for (let index = 0; index < text.length; index += 1) {
    bytes[index] = text.charCodeAt(index) & 0xff;
  }
  return bytes;
}

function base64UrlJson(value: unknown): string {
  return base64Url(asciiBytes(JSON.stringify(value)));
}

function pemToBytes(pem: string): Uint8Array {
  const body = pem.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  return base64Decode(body);
}

/** Copies a typed array into a plain ArrayBuffer for WebCrypto. */
function arrayBufferOf(bytes: Uint8Array): ArrayBuffer {
  return bytes.buffer.slice(
    bytes.byteOffset,
    bytes.byteOffset + bytes.byteLength,
  ) as ArrayBuffer;
}

async function accessToken(account: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cachedAccessToken && cachedAccessToken.expiresAt > now + 60) {
    return cachedAccessToken.value;
  }

  const header = base64UrlJson({ alg: "RS256", typ: "JWT" });
  const claims = base64UrlJson({
    iss: account.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  });
  const assertion = `${header}.${claims}`;

  const keyBytes = pemToBytes(account.private_key);
  const key = await crypto.subtle.importKey(
    "pkcs8",
    arrayBufferOf(keyBytes),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = new Uint8Array(
    await crypto.subtle.sign(
      "RSASSA-PKCS1-v1_5",
      key,
      arrayBufferOf(asciiBytes(assertion)),
    ),
  );
  const jwt = `${assertion}.${base64Url(signature)}`;

  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body:
      "grant_type=" +
      encodeURIComponent("urn:ietf:params:oauth:grant-type:jwt-bearer") +
      "&assertion=" +
      encodeURIComponent(jwt),
  });
  if (!response.ok) {
    throw new Error(
      `FCM token exchange failed (${response.status}): ${await response.text()}`,
    );
  }
  const payload = (await response.json()) as {
    access_token?: string;
    expires_in?: number;
  };
  if (!payload.access_token) {
    throw new Error("FCM token exchange returned no access token.");
  }
  const ttl = payload.expires_in ?? 3600;
  cachedAccessToken = {
    value: payload.access_token,
    expiresAt: now + ttl,
  };
  return payload.access_token;
}

async function sendToToken(
  account: ServiceAccount,
  token: string,
  title: string,
  body: string,
  type: string,
  route: string | null,
): Promise<"sent" | "invalid"> {
  const access = await accessToken(account);
  const response = await fetch(
    `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${access}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        message: {
          token,
          notification: { title, body },
          data: { type, route: route ?? "" },
          android: {
            priority: "HIGH",
            notification: {
              sound: "default",
            },
          },
        },
      }),
    },
  );
  if (response.ok) return "sent";
  if (response.status === 404 || response.status === 400) return "invalid";
  throw new Error(
    `FCM send failed (${response.status}): ${await response.text()}`,
  );
}

/**
 * Sends the OS push for a stored notification. Missing Firebase credentials
 * are non-fatal: the in-app feed still works, so deployments without push
 * configured simply skip delivery.
 */
export const push = internalAction({
  args: {
    userId: v.number(),
    title: v.string(),
    body: v.string(),
    route: v.union(v.string(), v.null()),
    type: v.string(),
  },
  handler: async (ctx, args) => {
    const account = serviceAccount();
    if (!account) return { sent: 0, skipped: "firebase_not_configured" };
    const tokens: string[] = await ctx.runQuery(
      internal.api.notifications.tokensForUser,
      { userId: args.userId },
    );
    let sent = 0;
    for (const token of tokens) {
      try {
        const outcome = await sendToToken(
          account,
          token,
          args.title,
          args.body,
          args.type,
          args.route,
        );
        if (outcome === "sent") {
          sent += 1;
        } else {
          await ctx.runMutation(internal.api.notifications.removeToken, {
            fcmToken: token,
          });
        }
      } catch (error) {
        console.warn("FCM push failed", error);
      }
    }
    return { sent, tokens: tokens.length };
  },
});
