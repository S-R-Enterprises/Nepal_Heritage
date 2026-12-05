import type { MutationCtx } from "../_generated/server";
import { nextId } from "./ids";
import { now } from "./time";

export async function writeAudit(
  ctx: MutationCtx,
  entry: {
    actorId: number | null;
    action: string;
    targetType: string;
    targetId: number;
    details?: unknown;
  },
): Promise<void> {
  await ctx.db.insert("auditLogs", {
    id: await nextId(ctx),
    actorId: entry.actorId,
    action: entry.action,
    targetType: entry.targetType,
    targetId: entry.targetId,
    details: entry.details ?? null,
    createdAt: now(),
  });
}
