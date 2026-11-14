import type { Prisma } from '@prisma/client';

/** The audit delegate exists on both the Prisma client and a transaction client. */
type AuditClient = Pick<Prisma.TransactionClient, 'auditLog'>;

export interface AuditInput {
  actorId: bigint;
  action: string;
  targetType: string;
  targetId: bigint;
  details?: Prisma.InputJsonValue;
}

/**
 * Writes one audit row. Callers pass the same transaction client as the change
 * so an operator or admin action either lands with its audit trail or not at all.
 */
export function writeAudit(client: AuditClient, input: AuditInput) {
  return client.auditLog.create({
    data: {
      actorId: input.actorId,
      action: input.action,
      targetType: input.targetType,
      targetId: input.targetId,
      details: input.details,
    },
  });
}
