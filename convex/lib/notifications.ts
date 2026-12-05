import type { Doc } from "../_generated/dataModel";
import type { MutationCtx } from "../_generated/server";
import { nextId } from "./ids";

export type NotificationType = Doc<"notifications">["type"];

export interface NewNotification {
  userId: number;
  type: NotificationType;
  title: string;
  body: string;
  route?: string;
  data?: Record<string, unknown>;
}

/**
 * Persists a notification for the in-app feed. Callers are responsible for
 * scheduling the matching push (see `api/notifications.push`) so a push
 * failure can never roll back the friend or booking change that caused it.
 */
export async function createNotification(
  ctx: MutationCtx,
  input: NewNotification,
): Promise<Doc<"notifications">> {
  const id = await nextId(ctx, "notifications");
  const createdAt = Date.now();
  const docId = await ctx.db.insert("notifications", {
    id,
    userId: input.userId,
    type: input.type,
    title: input.title,
    body: input.body,
    route: input.route,
    data: input.data,
    createdAt,
  });
  return (await ctx.db.get(docId))!;
}
