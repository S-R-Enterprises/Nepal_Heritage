import { cronJobs } from "convex/server";
import { internal } from "./_generated/api";

/**
 * Replaces `server/src/jobs/scheduler.ts`.
 *
 * Convex crons only accept function references. `internal` is an untyped proxy
 * until `npx convex dev` regenerates `_generated/api`, hence the cast.
 */
const scheduled = internal as unknown as {
  jobs: {
    expireHolds: unknown;
    processGemPhotos: unknown;
    cleanGemArchives: unknown;
    reconcilePayments: unknown;
  };
};

const crons = cronJobs();

crons.interval(
  "expire booking holds",
  { minutes: 1 },
  scheduled.jobs.expireHolds as never,
  {},
);

crons.interval(
  "finish imported gem photos",
  { minutes: 5 },
  scheduled.jobs.processGemPhotos as never,
  {},
);

crons.interval(
  "clean gem photo archives",
  { hours: 1 },
  scheduled.jobs.cleanGemArchives as never,
  {},
);

crons.cron(
  "reconcile yesterday's payments",
  "15 0 * * *",
  scheduled.jobs.reconcilePayments as never,
  {},
);

export default crons;
