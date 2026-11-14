/** Business rules that decision tables can test without a database. */

export const GEM_DECISIONS = ['approved', 'rejected', 'needs_changes'] as const;
export type GemDecision = (typeof GEM_DECISIONS)[number];

/** Only a paid booking can be refunded; a refunded one is already settled. */
export function canRefundBooking(status: string): boolean {
  return status === 'paid';
}

/** XP is paid when a gem first moves into the approved state, never twice. */
export function awardsGemXp(previousStatus: string, decision: GemDecision): boolean {
  return decision === 'approved' && previousStatus !== 'approved';
}

/** The last admin cannot demote themselves or anyone else. */
export function blocksLastAdmin(
  targetRole: string,
  newRole: string,
  adminCount: number,
): boolean {
  return targetRole === 'admin' && newRole !== 'admin' && adminCount <= 1;
}
