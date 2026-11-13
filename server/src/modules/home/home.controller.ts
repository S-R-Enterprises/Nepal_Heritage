import type { Request, Response } from 'express';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { languageFrom } from '../../common/utils/i18n';
import { unauthorized } from '../../common/errors/AppError';
import { getHome } from './home.service';

export const home = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  res.json({ data: await getHome(req.user, languageFrom(req)) });
});
