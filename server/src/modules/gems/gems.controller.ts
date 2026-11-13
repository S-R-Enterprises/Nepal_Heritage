import type { Request, Response } from 'express';
import type { z } from 'zod';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { parsePagination } from '../../common/utils/pagination';
import { unauthorized } from '../../common/errors/AppError';
import { createGem, getGem, listGems, myGems } from './gems.service';
import type { gemListQuery } from './gems.schemas';

function requireUser(req: Request) {
  if (!req.user) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  return req.user;
}

export const gems = asyncHandler(async (req: Request, res: Response) => {
  const pagination = parsePagination(req);
  res.json(await listGems(req.query as unknown as z.infer<typeof gemListQuery>, pagination));
});

export const gemDetail = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({ data: await getGem(req.params.id as unknown as bigint, user) });
});

export const submitGem = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.status(201).json({ data: await createGem(user.id, req.body) });
});

export const myGemList = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({ data: await myGems(user.id) });
});
