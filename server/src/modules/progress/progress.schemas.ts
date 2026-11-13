import { z } from 'zod';

export const leaderboardQuery = z.object({
  period: z.enum(['month', 'season', 'all']).default('all'),
  scope: z.enum(['global']).default('global'),
});
