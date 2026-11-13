import type { AppLanguage } from '../../common/utils/i18n';
import type { Pagination } from '../../common/utils/pagination';
import type { AuthenticatedUser } from '../../common/types/auth';
import { getProgress, getLeaderboard } from '../progress/progress.service';
import { listSites } from '../sites/sites.service';
import { listRoutes } from '../treks/treks.service';
import { listEvents } from '../events/events.service';
import { latestApprovedGems } from '../gems/gems.service';

const firstPage = (take: number): Pagination => ({ page: 1, pageSize: take, skip: 0, take });

export async function getHome(user: AuthenticatedUser, lang: AppLanguage) {
  const [progress, sites, routes, festivals, gems, leaderboard] = await Promise.all([
    getProgress(user.id),
    listSites(user.countryCode, lang, {}, firstPage(6)),
    listRoutes(lang, {}, firstPage(5)),
    listEvents(lang, { when: 'upcoming' } as never, firstPage(4)),
    latestApprovedGems(4),
    getLeaderboard(user.id, { period: 'all', scope: 'global' }),
  ]);

  const upcomingEvent = festivals.data[0] ?? null;

  return {
    user: {
      id: user.id,
      name: user.name,
      nickname: user.nickname,
      countryCode: user.countryCode,
    },
    progress: {
      totalXp: progress.user.totalXp,
      levelNo: progress.level.levelNo,
      levelName: progress.level.name,
      xpIntoLevel: progress.level.xpIntoLevel,
      xpForNext: progress.level.xpForNext,
      nextLevel: progress.level.next,
      sitesVisited: progress.stats.sitesVisited,
      badges: progress.stats.badges,
    },
    upcomingEvent,
    festivals: festivals.data,
    sites: sites.data,
    routes: routes.data,
    gems,
    leaderboard: {
      top: leaderboard.data.slice(0, 3),
      me: leaderboard.me,
    },
  };
}
