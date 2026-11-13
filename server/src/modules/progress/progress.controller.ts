import type { Request, Response } from 'express';
import type { z } from 'zod';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { unauthorized } from '../../common/errors/AppError';
import { getLeaderboard, getProgress, listLevels } from './progress.service';
import type { leaderboardQuery } from './progress.schemas';

function userId(req: Request): bigint {
  if (!req.user) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  return req.user.id;
}

export const myProgress = asyncHandler(async (req: Request, res: Response) => {
  res.json({ data: await getProgress(userId(req)) });
});

export const leaderboard = asyncHandler(async (req: Request, res: Response) => {
  res.json(
    await getLeaderboard(
      userId(req),
      req.query as unknown as z.infer<typeof leaderboardQuery>,
    ),
  );
});

export const levels = asyncHandler(async (_req: Request, res: Response) => {
  res.json({ data: await listLevels() });
});
