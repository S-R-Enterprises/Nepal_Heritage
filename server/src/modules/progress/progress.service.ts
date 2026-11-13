import type { z } from 'zod';
import { prisma } from '../../db/prisma';
import { notFound } from '../../common/errors/AppError';
import type { leaderboardQuery } from './progress.schemas';

type LeaderboardQuery = z.infer<typeof leaderboardQuery>;

function startFor(period: 'month' | 'season'): Date {
  const now = new Date();
  if (period === 'month') {
    return new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), 1));
  }
  return new Date(now.getTime() - 90 * 86_400_000);
}

export async function getProgress(userId: bigint) {
  const user = await prisma.user.findUnique({ where: { id: userId } });
  if (!user) throw notFound('USER_NOT_FOUND', 'Your profile could not be found.');

  const [levels, visits, badges, checkins, treks, recentXp] = await Promise.all([
    prisma.level.findMany({ orderBy: { levelNo: 'asc' } }),
    prisma.visit.findMany({
      where: { userId },
      include: { site: { select: { id: true, name: true, nameNe: true } } },
      orderBy: { visitedAt: 'desc' },
    }),
    prisma.userBadge.findMany({
      where: { userId },
      include: { badge: true },
      orderBy: { earnedAt: 'desc' },
    }),
    prisma.xpEvent.count({ where: { userId, type: 'event_checkin' } }),
    prisma.xpEvent.count({ where: { userId, type: 'trek_complete' } }),
    prisma.xpEvent.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      take: 10,
    }),
  ]);

  const currentLevel = levels.find((level) => level.levelNo === user.levelNo);
  const nextLevel = levels.find((level) => level.levelNo > user.levelNo) ?? null;

  const seen = new Set<string>();
  const stamps = [];
  for (const visit of visits) {
    const key = visit.site.id.toString();
    if (seen.has(key)) continue;
    seen.add(key);
    stamps.push({
      siteId: visit.site.id,
      name: visit.site.name,
      nameNe: visit.site.nameNe,
      visitedAt: visit.visitedAt,
    });
  }

  return {
    user: {
      id: user.id,
      name: user.name,
      nickname: user.nickname,
      totalXp: user.totalXp,
      levelNo: user.levelNo,
      leaderboardOptIn: user.leaderboardOptIn,
    },
    level: {
      levelNo: user.levelNo,
      name: currentLevel?.name ?? 'Traveller',
      xpRequired: currentLevel?.xpRequired ?? 0,
      next: nextLevel
        ? { levelNo: nextLevel.levelNo, name: nextLevel.name, xpRequired: nextLevel.xpRequired }
        : null,
      xpIntoLevel: Math.max(0, user.totalXp - (currentLevel?.xpRequired ?? 0)),
      xpForNext: nextLevel
        ? Math.max(1, nextLevel.xpRequired - (currentLevel?.xpRequired ?? 0))
        : null,
    },
    levels: levels.map((level) => ({
      levelNo: level.levelNo,
      name: level.name,
      xpRequired: level.xpRequired,
      achieved: user.totalXp >= level.xpRequired,
      current: level.levelNo === user.levelNo,
    })),
    stats: {
      siteVisits: visits.length,
      sitesVisited: stamps.length,
      eventCheckins: checkins,
      treksCompleted: treks,
      badges: badges.length,
    },
    stamps,
    badges: badges.map((entry) => ({
      code: entry.badge.code,
      name: entry.badge.name,
      description: entry.badge.description,
      earnedAt: entry.earnedAt,
    })),
    recentXp: recentXp.map((event) => ({
      id: event.id,
      type: event.type,
      points: event.points,
      createdAt: event.createdAt,
    })),
  };
}

export async function getLeaderboard(userId: bigint, query: LeaderboardQuery) {
  const me = await prisma.user.findUnique({
    where: { id: userId },
    select: { id: true, leaderboardOptIn: true, totalXp: true, levelNo: true },
  });
  if (!me) throw notFound('USER_NOT_FOUND', 'Your profile could not be found.');

  if (query.period === 'all') {
    const users = await prisma.user.findMany({
      where: { leaderboardOptIn: true, deletedAt: null },
      orderBy: [{ totalXp: 'desc' }, { createdAt: 'asc' }],
      take: 50,
      select: {
        id: true,
        name: true,
        nickname: true,
        totalXp: true,
        levelNo: true,
      },
    });

    const data = users.map((user, index) => ({
      rank: index + 1,
      userId: user.id,
      name: user.nickname ?? user.name,
      totalXp: user.totalXp,
      levelNo: user.levelNo,
      isMe: user.id === userId,
    }));

    return {
      period: query.period,
      scope: query.scope,
      data,
      me: me.leaderboardOptIn
        ? {
            rank: data.find((entry) => entry.isMe)?.rank ?? null,
            totalXp: me.totalXp,
            optedIn: true,
          }
        : { rank: null, totalXp: me.totalXp, optedIn: false },
    };
  }

  const since = startFor(query.period);
  const [groups, optedInUsers] = await Promise.all([
    prisma.xpEvent.groupBy({
      by: ['userId'],
      where: { createdAt: { gte: since } },
      _sum: { points: true },
    }),
    prisma.user.findMany({
      where: { leaderboardOptIn: true, deletedAt: null },
      select: { id: true, name: true, nickname: true, levelNo: true },
    }),
  ]);

  const pointsByUser = new Map<string, number>();
  for (const group of groups) {
    pointsByUser.set(group.userId.toString(), group._sum.points ?? 0);
  }

  const ranked = optedInUsers
    .map((user) => ({
      userId: user.id,
      name: user.nickname ?? user.name,
      totalXp: pointsByUser.get(user.id.toString()) ?? 0,
      levelNo: user.levelNo,
    }))
    .sort((a, b) => b.totalXp - a.totalXp);

  const data = ranked.slice(0, 50).map((entry, index) => ({
    rank: index + 1,
    ...entry,
    isMe: entry.userId === userId,
  }));

  const myIndex = ranked.findIndex((entry) => entry.userId === userId);
  const myXp = pointsByUser.get(userId.toString()) ?? 0;

  return {
    period: query.period,
    scope: query.scope,
    data,
    me: me.leaderboardOptIn
      ? { rank: myIndex >= 0 ? myIndex + 1 : ranked.length + 1, totalXp: myXp, optedIn: true }
      : { rank: null, totalXp: myXp, optedIn: false },
  };
}

export async function listLevels() {
  return prisma.level.findMany({ orderBy: { levelNo: 'asc' } });
}
