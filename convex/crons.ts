import { cronJobs } from "convex/server";
import { internal } from "./_generated/api";

const crons = cronJobs();

/**
 * Expire unpaid booking holds. Payment initiation and confirmation also
 * check the deadline, so this job only keeps the stored status accurate for
 * list screens and admin reports.
 */
crons.interval(
  "expire booking holds",
  { minutes: 1 },
  internal.api.bookings.expireStale,
  {},
);

export default crons;
