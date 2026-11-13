import { Router } from 'express';
import { validate } from '../../common/middleware/validate';
import { leaderboard, levels, myProgress } from './progress.controller';
import { leaderboardQuery } from './progress.schemas';

export const progressRoutes = Router();

progressRoutes.get('/me/progress', myProgress);
progressRoutes.get('/leaderboard', validate(leaderboardQuery, 'query'), leaderboard);
progressRoutes.get('/levels', levels);
