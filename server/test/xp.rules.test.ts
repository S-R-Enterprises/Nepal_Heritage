import { describe, expect, it } from 'vitest';
import {
  DAILY_XP_CAP,
  dailyRemaining,
  earnedBadgeCodes,
  levelFor,
  type BadgeEvidence,
} from '../src/modules/progress/xp.rules';

const LEVELS = [
  { levelNo: 1, name: 'Yatri', xpRequired: 0 },
  { levelNo: 2, name: 'Khoji', xpRequired: 300 },
  { levelNo: 3, name: 'Ghumante', xpRequired: 600 },
  { levelNo: 4, name: 'Sanskriti Premi', xpRequired: 1000 },
  { levelNo: 5, name: 'Dharohar Rakshak', xpRequired: 1500 },
];

function evidence(overrides: Partial<BadgeEvidence> = {}): BadgeEvidence {
  return {
    visitedSiteIds: [],
    patanVisits: 0,
    checkedInEventIds: [],
    indraJatraEventIds: [],
    owned: [],
    ...overrides,
  };
}

describe('levelFor', () => {
  it('stays at level 1 before the first threshold', () => {
    expect(levelFor(0, LEVELS)).toBe(1);
    expect(levelFor(299, LEVELS)).toBe(1);
  });

  it('uses the highest threshold reached', () => {
    expect(levelFor(300, LEVELS)).toBe(2);
    expect(levelFor(599, LEVELS)).toBe(2);
    expect(levelFor(1000, LEVELS)).toBe(4);
    expect(levelFor(5000, LEVELS)).toBe(5);
  });

  it('ignores unsorted levels', () => {
    expect(levelFor(650, [...LEVELS].reverse())).toBe(3);
  });
});

describe('dailyRemaining', () => {
  it('allows the full cap on a fresh day', () => {
    expect(dailyRemaining(0)).toBe(DAILY_XP_CAP);
  });

  it('never returns a negative amount', () => {
    expect(dailyRemaining(DAILY_XP_CAP)).toBe(0);
    expect(dailyRemaining(DAILY_XP_CAP + 500)).toBe(0);
    expect(dailyRemaining(-20)).toBe(DAILY_XP_CAP);
  });

  it('honours a custom cap', () => {
    expect(dailyRemaining(40, 100)).toBe(60);
  });
});

describe('earnedBadgeCodes', () => {
  it('awards the valley badge after seven distinct sites', () => {
    const codes = earnedBadgeCodes(
      evidence({ visitedSiteIds: ['1', '2', '3', '4', '5', '6', '7'] }),
    );
    expect(codes).toContain('valley_explorer');
  });

  it('does not count repeat visits towards seven sites', () => {
    const codes = earnedBadgeCodes(
      evidence({ visitedSiteIds: ['1', '1', '1', '1', '1', '1', '1'] }),
    );
    expect(codes).not.toContain('valley_explorer');
  });

  it('awards the Patan circuit after three Patan visits', () => {
    expect(earnedBadgeCodes(evidence({ patanVisits: 3 }))).toContain('patan_circuit');
    expect(earnedBadgeCodes(evidence({ patanVisits: 2 }))).not.toContain('patan_circuit');
  });

  it('awards the festival badge only for an Indra Jatra check-in', () => {
    expect(
      earnedBadgeCodes(
        evidence({ checkedInEventIds: ['9'], indraJatraEventIds: ['9'] }),
      ),
    ).toContain('indra_jatra_2026');

    expect(
      earnedBadgeCodes(
        evidence({ checkedInEventIds: ['8'], indraJatraEventIds: ['9'] }),
      ),
    ).not.toContain('indra_jatra_2026');
  });

  it('never returns a badge the user already owns', () => {
    const codes = earnedBadgeCodes(
      evidence({
        visitedSiteIds: ['1', '2', '3', '4', '5', '6', '7'],
        patanVisits: 3,
        owned: ['valley_explorer', 'patan_circuit'],
      }),
    );
    expect(codes).toEqual([]);
  });
});
