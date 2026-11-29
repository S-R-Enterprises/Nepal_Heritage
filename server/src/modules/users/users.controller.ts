import type { Request, Response } from 'express';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { unauthorized } from '../../common/errors/AppError';
import {
  deleteMe,
  exportMe,
  getMe,
  registerDeviceToken,
  searchUsers,
  updateMe,
} from './users.service';

function userId(req: Request): bigint {
  if (!req.user) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  return req.user.id;
}

export const me = asyncHandler(async (req: Request, res: Response) => {
  res.json({ data: await getMe(userId(req)) });
});

export const patchMe = asyncHandler(async (req: Request, res: Response) => {
  res.json({ data: await updateMe(userId(req), req.body) });
});

export const removeMe = asyncHandler(async (req: Request, res: Response) => {
  await deleteMe(userId(req));
  res.status(204).send();
});

export const exportData = asyncHandler(async (req: Request, res: Response) => {
  res.json({ data: await exportMe(userId(req)) });
});

export const search = asyncHandler(async (req: Request, res: Response) => {
  const q = (req.query as { q?: string }).q ?? '';
  res.json(await searchUsers(userId(req), q));
});

export const addDeviceToken = asyncHandler(async (req: Request, res: Response) => {
  const token = await registerDeviceToken(userId(req), req.body);
  res.status(201).json({ data: token });
});
