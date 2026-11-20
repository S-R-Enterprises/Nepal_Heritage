/** Business rules that decision tables can test without a database. */

export const GEM_DECISIONS = ['approved', 'rejected', 'needs_changes'] as const;
export type GemDecision = (typeof GEM_DECISIONS)[number];

/** Only a paid booking can be refunded; a refunded one is already settled. */
export function canRefundBooking(status: string): boolean {
  return status === 'paid';
}

/** Flags that must be cleared by an editor before a gem can earn XP. */
export const XP_BLOCKING_FLAGS = ['mocked_location', 'near_duplicate'] as const;

/** Flags left after an editor explicitly clears some of them. */
export function unclearedFlags(flags: string[], clearedFlags: string[] = []): string[] {
  return flags.filter((flag) => !clearedFlags.includes(flag));
}

/**
 * XP is paid when a gem first moves into the approved state, never twice, and
 * never while a fraud flag remains. Existing two-argument callers keep the old
 * behaviour (no flags to block).
 */
export function awardsGemXp(
  previousStatus: string,
  decision: GemDecision,
  flags: string[] = [],
  clearedFlags: string[] = [],
): boolean {
  if (decision !== 'approved' || previousStatus === 'approved') return false;
  const remaining = unclearedFlags(flags, clearedFlags);
  return !remaining.some((flag) => (XP_BLOCKING_FLAGS as readonly string[]).includes(flag));
}

/** The last admin cannot demote themselves or anyone else. */
export function blocksLastAdmin(targetRole: string, newRole: string, adminCount: number): boolean {
  return targetRole === 'admin' && newRole !== 'admin' && adminCount <= 1;
}
