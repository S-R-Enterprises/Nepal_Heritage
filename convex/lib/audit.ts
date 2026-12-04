import type { MutationCtx } from "../_generated/server";
import { nextId } from "./ids";

export async function writeAudit(
  ctx: MutationCtx,
  input: {
    actorId?: number | null;
    action: string;
    targetType: string;
    targetId: number;
    details?: unknown;
  },
): Promise<void> {
  await ctx.db.insert("auditLogs", {
    id: await nextId(ctx, "auditLogs"),
    actorId: input.actorId ?? undefined,
    action: input.action,
    targetType: input.targetType,
    targetId: input.targetId,
    details: input.details,
    createdAt: Date.now(),
  });
}
