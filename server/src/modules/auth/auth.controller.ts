import type { Request, Response } from 'express';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { unauthorized } from '../../common/errors/AppError';
import { syncUser } from './auth.service';

export const sync = asyncHandler(async (req: Request, res: Response) => {
  if (!req.firebase) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');

  const result = await syncUser(req.firebase, req.body);
  res.status(result.created ? 201 : 200).json({ data: result.user });
});
