import type { Request, Response } from 'express';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { unauthorized } from '../../common/errors/AppError';
import { createUploadUrl } from './uploads.service';

export const upload = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  res.status(201).json({ data: await createUploadUrl(req.user.id, req.body) });
});
