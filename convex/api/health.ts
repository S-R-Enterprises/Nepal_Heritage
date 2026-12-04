import { internalQuery } from "../_generated/server";
import { apiArgs } from "../lib/args";
import { raw } from "../lib/api";

export const health = internalQuery({
  args: apiArgs,
  handler: async () => {
    return raw({
      status: "ok",
      service: "nepal-heritage-api",
      environment: process.env.PAYMENTS_MODE === "live" ? "production" : "development",
      timestamp: new Date().toISOString(),
      runtime: "convex",
    });
  },
});
