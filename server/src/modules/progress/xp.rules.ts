/** XP a user can earn per UTC day; stops farming one cheap action in a loop. */
export const DAILY_XP_CAP = 1_000;

export const VALLEY_SITE_COUNT = 7;
export const PATAN_VISITS = 3;

export interface LevelRow {
  levelNo: number;
  name: string;
  xpRequired: number;
}

/** Highest level whose threshold the total has reached. Order and gaps do not matter. */
export function levelFor(totalXp: number, levels: readonly LevelRow[]): number {
  let current = 1;
  for (const level of levels) {
    if (totalXp >= level.xpRequired && level.levelNo > current) current = level.levelNo;
  }
  return current;
}

/** XP still allowed today, given what the ledger already holds. */
export function dailyRemaining(usedToday: number, cap = DAILY_XP_CAP): number {
  return Math.max(0, cap - Math.max(0, usedToday));
}

export interface BadgeEvidence {
  /** Distinct site ids the user has visited. */
  visitedSiteIds: readonly string[];
  /** Visits to any site whose name contains "Patan". */
  patanVisits: number;
  /** Event ids the user checked in at. */
  checkedInEventIds: readonly string[];
  /** Ids of the events that carry the Indra Jatra name. */
  indraJatraEventIds: readonly string[];
  /** Badge codes the user already owns. */
  owned: readonly string[];
}

/**
 * Pure badge rule table. Only rules with a verified event source are here;
 * badges such as the etiquette quiz stay unearned until that feature exists.
 */
export function earnedBadgeCodes(evidence: BadgeEvidence): string[] {
  const owned = new Set(evidence.owned);
  const earned: string[] = [];

  if (!owned.has('valley_explorer') && new Set(evidence.visitedSiteIds).size >= VALLEY_SITE_COUNT) {
    earned.push('valley_explorer');
  }
  if (!owned.has('patan_circuit') && evidence.patanVisits >= PATAN_VISITS) {
    earned.push('patan_circuit');
  }
  if (
    !owned.has('indra_jatra_2026') &&
    evidence.checkedInEventIds.some((id) => evidence.indraJatraEventIds.includes(id))
  ) {
    earned.push('indra_jatra_2026');
  }

  return earned;
}
