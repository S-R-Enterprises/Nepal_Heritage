import { v } from "convex/values";
import { internalMutation, internalQuery } from "../_generated/server";
import { apiArgs } from "../lib/args";
import {
  fail,
  isRecord,
  noContent,
  ok,
  readBoolean,
  readString,
  validationError,
} from "../lib/api";
import { findUserByUid, publicUser, requireUser } from "../lib/auth";
import { writeAudit } from "../lib/audit";
import { nextId } from "../lib/ids";
import { iso } from "../lib/time";

function bootstrapAdmins(): Set<string> {
  const raw = process.env.ADMIN_EMAILS ?? "";
  return new Set(
    raw
      .split(",")
      .map((value) => value.trim().toLowerCase())
      .filter(Boolean),
  );
}

function isBootstrapAdmin(email: string | null | undefined): boolean {
  return Boolean(email && bootstrapAdmins().has(email.trim().toLowerCase()));
}

async function userByEmail(ctx: Parameters<typeof findUserByUid>[0], email: string) {
  const target = email.trim().toLowerCase();
  const all = await ctx.db.query("users").collect();
  return all.find((user) => user.email.toLowerCase() === target) ?? null;
}

export const sync = internalMutation({
  args: {
    uid: v.string(),
    email: v.union(v.string(), v.null()),
    emailVerified: v.boolean(),
    identityName: v.union(v.string(), v.null()),
    lang: v.union(v.literal("en"), v.literal("ne")),
    body: v.any(),
  },
  handler: async (ctx, args) => {
    const input = isRecord(args.body) ? args.body : {};
    const existing = await findUserByUid(ctx, args.uid);

    if (existing) {
      if (existing.deletedAt) {
        return fail(
          409,
          "ACCOUNT_DELETED",
          "This account was deleted. Contact support if you need it restored.",
        );
      }
      if (isBootstrapAdmin(existing.email) && existing.role !== "admin") {
        await ctx.db.patch(existing._id, { role: "admin" });
        await writeAudit(ctx, {
          action: "system.admin.bootstrap",
          targetType: "user",
          targetId: existing.id,
          details: { email: existing.email, source: "ADMIN_EMAILS" },
        });
        const promoted = await ctx.db.get(existing._id);
        return ok(publicUser(promoted!), 200);
      }
      return ok(publicUser(existing), 200);
    }

    const email = args.email?.trim();
    if (!email) {
      return fail(
        400,
        "EMAIL_REQUIRED",
        "Your sign-in method did not provide an email address.",
      );
    }

    const emailTaken = await userByEmail(ctx, email);
    if (emailTaken) {
      if (emailTaken.deletedAt) {
        return fail(
          409,
          "ACCOUNT_DELETED",
          "This account was deleted. Contact support if you need it restored.",
        );
      }
      if (!args.emailVerified) {
        return fail(
          409,
          "EMAIL_IN_USE",
          "An account with this email already exists. Sign in with the original method.",
        );
      }
      await ctx.db.patch(emailTaken._id, { firebaseUid: args.uid });
      await writeAudit(ctx, {
        action: "system.auth.link",
        targetType: "user",
        targetId: emailTaken.id,
        details: {
          email: emailTaken.email,
          fromUid: emailTaken.firebaseUid,
          toUid: args.uid,
          source: "verified-email",
        },
      });
      let linked = (await ctx.db.get(emailTaken._id))!;
      if (isBootstrapAdmin(linked.email) && linked.role !== "admin") {
        await ctx.db.patch(linked._id, { role: "admin" });
        await writeAudit(ctx, {
          action: "system.admin.bootstrap",
          targetType: "user",
          targetId: linked.id,
          details: { email: linked.email, source: "ADMIN_EMAILS" },
        });
        linked = (await ctx.db.get(linked._id))!;
      }
      return ok(publicUser(linked), 200);
    }

    const countryCode = readString(input.countryCode)?.trim().toUpperCase();
    if (!countryCode || countryCode.length !== 2) {
      return validationError("Choose your country.", {
        countryCode: ["Use a two-letter country code."],
      });
    }
    const languageRaw = readString(input.language);
    const language = languageRaw === "ne" ? "ne" : "en";
    const role = isBootstrapAdmin(email) ? "admin" : "traveler";
    const name =
      readString(input.name)?.trim() ||
      args.identityName?.trim() ||
      email.split("@")[0] ||
      "Traveller";

    const id = await nextId(ctx, "users");
    await ctx.db.insert("users", {
      id,
      firebaseUid: args.uid,
      name,
      email,
      phone: readString(input.phone) ?? undefined,
      countryCode,
      role,
      leaderboardOptIn: false,
      language,
      totalXp: 0,
      levelNo: 1,
      createdAt: Date.now(),
    });
    if (role === "admin") {
      await writeAudit(ctx, {
        action: "system.admin.bootstrap",
        targetType: "user",
        targetId: id,
        details: { email, source: "ADMIN_EMAILS" },
      });
    }
    const created = (await userByEmail(ctx, email))!;
    return ok(publicUser(created), 201);
  },
});

export const me = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    return ok(publicUser(auth.user));
  },
});

export const updateMe = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const user = auth.user;
    const input = isRecord(args.body) ? args.body : {};

    const patch: Record<string, unknown> = {};
    if (input.name !== undefined) {
      const name = readString(input.name)?.trim();
      if (!name || name.length > 120) {
        return validationError("Enter a valid name.", {
          name: ["Use 1 to 120 characters."],
        });
      }
      patch.name = name;
    }
    if (input.phone !== undefined) {
      patch.phone = input.phone === null ? undefined : readString(input.phone);
    }
    if (input.countryCode !== undefined) {
      const code = readString(input.countryCode)?.trim().toUpperCase();
      if (!code || code.length !== 2) {
        return validationError("Choose a valid country.", {
          countryCode: ["Use a two-letter country code."],
        });
      }
      patch.countryCode = code;
    }
    if (input.language !== undefined) {
      const language = readString(input.language);
      if (language !== "en" && language !== "ne") {
        return validationError("Choose a supported language.", {
          language: ["Use en or ne."],
        });
      }
      patch.language = language;
    }
    if (input.nickname !== undefined) {
      if (input.nickname === null || input.nickname === "") {
        patch.nickname = undefined;
      } else {
        const nickname = readString(input.nickname)?.trim();
        if (
          !nickname ||
          nickname.length < 2 ||
          nickname.length > 40 ||
          !/^[A-Za-z0-9 ._-]+$/.test(nickname)
        ) {
          return validationError("Choose a valid nickname.", {
            nickname: ["Use 2 to 40 letters, numbers, spaces, dots, dashes or underscores."],
          });
        }
        const all = await ctx.db.query("users").collect();
        const clash = all.find(
          (row) =>
            row.id !== user.id &&
            row.nickname?.toLowerCase() === nickname.toLowerCase(),
        );
        if (clash) {
          return fail(409, "NICKNAME_TAKEN", "That nickname is already in use.");
        }
        patch.nickname = nickname;
      }
    }
    if (input.leaderboardOptIn !== undefined) {
      const optIn = readBoolean(input.leaderboardOptIn);
      if (optIn === undefined) {
        return validationError("Choose whether to join the leaderboard.");
      }
      patch.leaderboardOptIn = optIn;
    }
    if (Object.keys(patch).length === 0) {
      return validationError("Nothing to update.");
    }
    await ctx.db.patch(user._id, patch);
    return ok(publicUser((await ctx.db.get(user._id))!));
  },
});

export const deleteMe = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const user = auth.user;

    const gems = await ctx.db
      .query("gems")
      .withIndex("by_submitted", (q) => q.eq("submittedBy", user.id))
      .collect();
    for (const gem of gems) {
      const photos = await ctx.db
        .query("gemPhotos")
        .withIndex("by_gem", (q) => q.eq("gemId", gem.id))
        .collect();
      for (const photo of photos) await ctx.db.delete(photo._id);
      const events = await ctx.db
        .query("gemStatusEvents")
        .withIndex("by_gem", (q) => q.eq("gemId", gem.id))
        .collect();
      for (const event of events) await ctx.db.delete(event._id);
      await ctx.db.delete(gem._id);
    }

    const tokens = await ctx.db
      .query("deviceTokens")
      .withIndex("by_user", (q) => q.eq("userId", user.id))
      .collect();
    for (const token of tokens) await ctx.db.delete(token._id);

    await ctx.db.patch(user._id, {
      name: "Deleted traveller",
      email: `deleted+${user.id}@deleted.invalid`,
      firebaseUid: `deleted-${user.id}-${crypto.randomUUID()}`,
      phone: undefined,
      nickname: undefined,
      leaderboardOptIn: false,
      deletedAt: Date.now(),
    });
    return noContent();
  },
});

export const exportMe = internalQuery({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const user = auth.user;

    const bookings = await ctx.db
      .query("bookings")
      .withIndex("by_user", (q) => q.eq("userId", user.id))
      .collect();
    const bookingViews = [];
    for (const booking of bookings) {
      const items = await ctx.db
        .query("bookingItems")
        .withIndex("by_booking", (q) => q.eq("bookingId", booking.id))
        .collect();
      const itemViews = [];
      for (const item of items) {
        const ticketType = await ctx.db
          .query("ticketTypes")
          .withIndex("by_numeric_id", (q) => q.eq("id", item.ticketTypeId))
          .unique();
        const site = ticketType
          ? await ctx.db
              .query("sites")
              .withIndex("by_numeric_id", (q) => q.eq("id", ticketType.siteId))
              .unique()
          : null;
        const tickets = await ctx.db
          .query("tickets")
          .withIndex("by_item", (q) => q.eq("bookingItemId", item.id))
          .collect();
        itemViews.push({
          ...item,
          ticketType: ticketType ? { ...ticketType, site } : null,
          tickets,
        });
      }
      const payments = await ctx.db
        .query("payments")
        .withIndex("by_booking", (q) => q.eq("bookingId", booking.id))
        .collect();
      bookingViews.push({ ...booking, items: itemViews, payments });
    }

    const visits = await ctx.db
      .query("visits")
      .withIndex("by_user", (q) => q.eq("userId", user.id))
      .collect();
    const visitViews = [];
    for (const visit of visits) {
      const site = await ctx.db
        .query("sites")
        .withIndex("by_numeric_id", (q) => q.eq("id", visit.siteId))
        .unique();
      visitViews.push({ ...visit, site });
    }
    const xpEvents = await ctx.db
      .query("xpEvents")
      .withIndex("by_user_created", (q) => q.eq("userId", user.id))
      .collect();
    const submittedGems = await ctx.db
      .query("gems")
      .withIndex("by_submitted", (q) => q.eq("submittedBy", user.id))
      .collect();
    const gemViews = [];
    for (const gem of submittedGems) {
      const photos = await ctx.db
        .query("gemPhotos")
        .withIndex("by_gem", (q) => q.eq("gemId", gem.id))
        .collect();
      gemViews.push({ ...gem, photos });
    }
    const userBadges = await ctx.db
      .query("userBadges")
      .withIndex("by_user", (q) => q.eq("userId", user.id))
      .collect();
    const allBadges = await ctx.db.query("badges").collect();
    const badgeViews = userBadges.map((userBadge) => ({
      ...userBadge,
      badge: allBadges.find((row) => row.id === userBadge.badgeId) ?? null,
    }));

    return ok({
      ...publicUser(user),
      createdAt: iso(user.createdAt),
      deletedAt: iso(user.deletedAt),
      bookings: bookingViews,
      visits: visitViews,
      xpEvents,
      submittedGems: gemViews,
      userBadges: badgeViews,
    });
  },
});

export const deviceToken = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const input = isRecord(args.body) ? args.body : {};
    const fcmToken = readString(input.fcmToken)?.trim();
    const platform = readString(input.platform);
    if (!fcmToken || fcmToken.length < 20 || fcmToken.length > 255) {
      return validationError("Enter a valid device token.", {
        fcmToken: ["Use 20 to 255 characters."],
      });
    }
    if (platform !== "android" && platform !== "ios") {
      return validationError("Choose a valid platform.", {
        platform: ["Use android or ios."],
      });
    }
    const existing = await ctx.db
      .query("deviceTokens")
      .withIndex("by_token", (q) => q.eq("fcmToken", fcmToken))
      .unique();
    if (existing) {
      await ctx.db.patch(existing._id, { userId: auth.user.id, platform });
      return ok(
        { id: existing.id, platform, createdAt: iso(existing.createdAt) },
        201,
      );
    }
    const id = await nextId(ctx, "deviceTokens");
    const createdAt = Date.now();
    await ctx.db.insert("deviceTokens", {
      id,
      userId: auth.user.id,
      fcmToken,
      platform,
      createdAt,
    });
    return ok({ id, platform, createdAt: iso(createdAt) }, 201);
  },
});

export const removeDeviceToken = internalMutation({
  args: apiArgs,
  handler: async (ctx, args) => {
    const auth = await requireUser(ctx, args.uid);
    if ("error" in auth) return auth.error;
    const query = isRecord(args.query) ? args.query : {};
    const input = isRecord(args.body) ? args.body : {};
    const fcmToken =
      readString(query.fcmToken)?.trim() ?? readString(input.fcmToken)?.trim();
    if (!fcmToken) {
      return validationError("Choose a device token to remove.", {
        fcmToken: ["A device token is required."],
      });
    }
    const existing = await ctx.db
      .query("deviceTokens")
      .withIndex("by_token", (q) => q.eq("fcmToken", fcmToken))
      .unique();
    // Never let one user unregister another user's device.
    if (existing && existing.userId === auth.user.id) {
      await ctx.db.delete(existing._id);
    }
    return noContent();
  },
});
