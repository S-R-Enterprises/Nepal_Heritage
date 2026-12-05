import { publicUser } from "../lib/maps";
import { badRequest, conflict, ok, unauthorized } from "../lib/errors";
import { requireUser } from "../lib/auth";
import { writeAudit } from "../lib/audit";
import { nextId } from "../lib/ids";
import { now } from "../lib/time";
import {
  asObject,
  assertKeys,
  optEnum,
  optString,
  reqString,
} from "../lib/validate";
import type { MutationHandler } from "./types";

function adminEmails(): Set<string> {
  const raw = (globalThis as { process?: { env?: Record<string, string | undefined> } }).process
    ?.env?.ADMIN_EMAILS ?? "";
  return new Set(
    raw
      .split(",")
      .map((email) => email.trim().toLowerCase())
      .filter(Boolean),
  );
}

function bootstrapAudit(userId: number, email: string) {
  return {
    actorId: null,
    action: "system.admin.bootstrap",
    targetType: "user",
    targetId: userId,
    details: { email, source: "ADMIN_EMAILS" },
  };
}

/** POST /auth/sync */
export const sync: MutationHandler = async ({ ctx, identity, body }) => {
  if (!identity) throw unauthorized("UNAUTHENTICATED", "Sign in to continue.");

  const input = asObject(body);
  assertKeys(input, ["name", "countryCode", "phone", "language"]);

  const countryCode = reqString(input.countryCode, "countryCode", 2, 2).toUpperCase();
  const name = optString(input.name, "name", 1, 120);
  const phone = input.phone === null ? null : optString(input.phone, "phone", 0, 20) ?? null;
  const language = optEnum(input.language, "language", ["en", "ne"] as const) ?? "en";

  const existing = await ctx.db
    .query("users")
    .withIndex("by_firebaseUid", (q) => q.eq("firebaseUid", identity.uid))
    .unique();

  if (existing) {
    if (existing.deletedAt) {
      throw conflict(
        "ACCOUNT_DELETED",
        "This account was deleted. Contact support if you need it restored.",
      );
    }

    if (adminEmails().has(existing.email.trim().toLowerCase()) && existing.role !== "admin") {
      await ctx.db.patch(existing._id, { role: "admin" });
      await writeAudit(ctx, bootstrapAudit(existing.id, existing.email));
      const promoted = await ctx.db.get(existing._id);
      return ok({ data: publicUser(promoted ?? existing) });
    }
    return ok({ data: publicUser(existing) });
  }

  const email = identity.email?.trim();
  if (!email) {
    throw badRequest(
      "EMAIL_REQUIRED",
      "Your sign-in method did not provide an email address.",
    );
  }
  const emailLower = email.toLowerCase();

  const emailTaken = await ctx.db
    .query("users")
    .withIndex("by_emailLower", (q) => q.eq("emailLower", emailLower))
    .unique();

  if (emailTaken) {
    if (emailTaken.deletedAt) {
      throw conflict(
        "ACCOUNT_DELETED",
        "This account was deleted. Contact support if you need it restored.",
      );
    }
    if (!identity.emailVerified) {
      throw conflict(
        "EMAIL_IN_USE",
        "An account with this email already exists. Sign in with the original method.",
      );
    }

    await ctx.db.patch(emailTaken._id, { firebaseUid: identity.uid });
    await writeAudit(ctx, {
      actorId: null,
      action: "system.auth.link",
      targetType: "user",
      targetId: emailTaken.id,
      details: {
        email: emailTaken.email,
        fromUid: emailTaken.firebaseUid,
        toUid: identity.uid,
        source: "verified-email",
      },
    });

    let linked = (await ctx.db.get(emailTaken._id)) ?? emailTaken;
    if (adminEmails().has(linked.email.trim().toLowerCase()) && linked.role !== "admin") {
      await ctx.db.patch(linked._id, { role: "admin" });
      await writeAudit(ctx, bootstrapAudit(linked.id, linked.email));
      linked = (await ctx.db.get(linked._id)) ?? linked;
    }
    return ok({ data: publicUser(linked) });
  }

  const role = adminEmails().has(emailLower) ? "admin" : "traveler";
  const id = await nextId(ctx);
  const createdAt = now();
  const docId = await ctx.db.insert("users", {
    id,
    firebaseUid: identity.uid,
    name: name || identity.name?.trim() || email.split("@")[0] || "Traveller",
    email,
    emailLower,
    phone,
    countryCode,
    role,
    nickname: null,
    leaderboardOptIn: false,
    language,
    totalXp: 0,
    levelNo: 1,
    createdAt,
    deletedAt: null,
  });

  if (role === "admin") await writeAudit(ctx, bootstrapAudit(id, email));

  const created = await ctx.db.get(docId);
  if (!created) throw new Error("User creation failed");
  return ok({ data: publicUser(created) }, 201);
};

/** POST /me/device-tokens */
export const addDeviceToken: MutationHandler = async ({ ctx, user, body }) => {
  const current = requireUser(user);
  const input = asObject(body);
  assertKeys(input, ["fcmToken", "platform"]);

  const fcmToken = reqString(input.fcmToken, "fcmToken", 20, 255);
  const platform = reqString(input.platform, "platform", 1, 10);
  if (platform !== "android" && platform !== "ios") {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: [],
      fieldErrors: { platform: ["Use android or ios."] },
    });
  }

  const existing = await ctx.db
    .query("deviceTokens")
    .withIndex("by_fcmToken", (q) => q.eq("fcmToken", fcmToken))
    .unique();

  if (existing) {
    await ctx.db.patch(existing._id, { userId: current.id, platform });
    return ok(
      {
        data: {
          id: existing.id,
          platform,
          createdAt: new Date(existing.createdAt).toISOString(),
        },
      },
      201,
    );
  }

  const id = await nextId(ctx);
  const createdAt = now();
  await ctx.db.insert("deviceTokens", {
    id,
    userId: current.id,
    fcmToken,
    platform,
    createdAt,
  });
  return ok(
    { data: { id, platform, createdAt: new Date(createdAt).toISOString() } },
    201,
  );
};
