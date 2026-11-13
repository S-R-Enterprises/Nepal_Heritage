import { Prisma, type XpType } from '@prisma/client';
import { prisma } from '../../db/prisma';
import { XP_VALUES } from '../../config/constants';
import {
  dailyRemaining,
  earnedBadgeCodes,
  levelFor,
  type BadgeEvidence,
  type LevelRow,
} from './xp.rules';

type Tx = Prisma.TransactionClient;

export interface BadgeAward {
  code: string;
  name: string;
}

export interface AwardOutcome {
  awarded: boolean;
  capped: boolean;
  points: number;
  totalXp: number;
  levelNo: number;
  levelUp: { levelNo: number; name: string } | null;
  badges: BadgeAward[];
}

function startOfUtcDay(now = new Date()): Date {
  return new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
}

async function currentUserXp(tx: Tx, userId: bigint) {
  const user = await tx.user.findUnique({
    where: { id: userId },
    select: { totalXp: true, levelNo: true },
  });
  return user ?? { totalXp: 0, levelNo: 1 };
}

async function loadLevels(tx: Tx): Promise<LevelRow[]> {
  return tx.level.findMany({
    orderBy: { xpRequired: 'asc' },
    select: { levelNo: true, name: true, xpRequired: true },
  });
}

async function badgeEvidence(tx: Tx, userId: bigint): Promise<BadgeEvidence> {
  const [visits, ownedRows, checkins, indraEvents] = await Promise.all([
    tx.visit.findMany({
      where: { userId },
      select: { siteId: true, site: { select: { name: true } } },
    }),
    tx.userBadge.findMany({
      where: { userId },
      select: { badge: { select: { code: true } } },
    }),
    tx.xpEvent.findMany({
      where: { userId, type: 'event_checkin' },
      select: { sourceId: true },
    }),
    tx.event.findMany({
      where: { name: { contains: 'Indra Jatra' } },
      select: { id: true },
    }),
  ]);

  return {
    visitedSiteIds: visits.map((visit) => visit.siteId.toString()),
    patanVisits: visits.filter((visit) => visit.site.name.includes('Patan')).length,
    checkedInEventIds: checkins.map((checkin) => checkin.sourceId.toString()),
    indraJatraEventIds: indraEvents.map((event) => event.id.toString()),
    owned: ownedRows.map((row) => row.badge.code),
  };
}

async function grantBadges(tx: Tx, userId: bigint): Promise<BadgeAward[]> {
  const codes = earnedBadgeCodes(await badgeEvidence(tx, userId));
  if (codes.length === 0) return [];

  const badges = await tx.badge.findMany({
    where: { code: { in: codes } },
    select: { id: true, code: true, name: true },
  });
  if (badges.length === 0) return [];

  await tx.userBadge.createMany({
    data: badges.map((badge) => ({ userId, badgeId: badge.id })),
    skipDuplicates: true,
  });

  return badges.map((badge) => ({ code: badge.code, name: badge.name }));
}

/**
 * Adds one XP row and moves the cached totals. Must run inside the same
 * transaction as the verified event (a scan, a check-in), so a failure rolls
 * back the visit and the XP together.
 */
export async function awardXp(
  tx: Tx,
  input: { userId: bigint; type: XpType; sourceId: bigint; points?: number },
): Promise<AwardOutcome> {
  const points = input.points ?? XP_VALUES[input.type];
  const current = await currentUserXp(tx, input.userId);
  const levels = await loadLevels(tx);

  const existing = await tx.xpEvent.findUnique({
    where: {
      userId_type_sourceId: {
        userId: input.userId,
        type: input.type,
        sourceId: input.sourceId,
      },
    },
    select: { points: true },
  });

  if (existing) {
    return {
      awarded: false,
      capped: false,
      points: existing.points,
      totalXp: current.totalXp,
      levelNo: current.levelNo,
      levelUp: null,
      badges: [],
    };
  }

  const used = await tx.xpEvent.aggregate({
    where: { userId: input.userId, createdAt: { gte: startOfUtcDay() } },
    _sum: { points: true },
  });
  const grant = Math.min(points, dailyRemaining(used._sum.points ?? 0));

  if (grant <= 0) {
    return {
      awarded: false,
      capped: true,
      points: 0,
      totalXp: current.totalXp,
      levelNo: current.levelNo,
      levelUp: null,
      badges: [],
    };
  }

  try {
    await tx.xpEvent.create({
      data: { userId: input.userId, type: input.type, sourceId: input.sourceId, points: grant },
    });
  } catch (error) {
    // Two scans can race on the unique key. The second one must not pay twice.
    if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === 'P2002') {
      return {
        awarded: false,
        capped: false,
        points: 0,
        totalXp: current.totalXp,
        levelNo: current.levelNo,
        levelUp: null,
        badges: [],
      };
    }
    throw error;
  }

  const updated = await tx.user.update({
    where: { id: input.userId },
    data: { totalXp: { increment: grant } },
    select: { totalXp: true, levelNo: true },
  });

  const levelNo = levelFor(updated.totalXp, levels);
  const levelUpRow = levels.find((level) => level.levelNo === levelNo);
  const levelUp =
    levelNo !== updated.levelNo && levelUpRow
      ? { levelNo: levelUpRow.levelNo, name: levelUpRow.name }
      : null;

  if (levelNo !== updated.levelNo) {
    await tx.user.update({ where: { id: input.userId }, data: { levelNo } });
  }

  const badges = await grantBadges(tx, input.userId);

  return {
    awarded: true,
    capped: grant < points,
    points: grant,
    totalXp: updated.totalXp,
    levelNo,
    levelUp,
    badges,
  };
}

/** Standalone award, for hooks outside a database transaction. */
export async function awardXpOutsideTransaction(input: {
  userId: bigint;
  type: XpType;
  sourceId: bigint;
  points?: number;
}): Promise<AwardOutcome> {
  return prisma.$transaction((tx) => awardXp(tx, input));
}
