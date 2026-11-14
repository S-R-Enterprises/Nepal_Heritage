import type { Request, Response } from 'express';
import type { z } from 'zod';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { parsePagination } from '../../common/utils/pagination';
import { unauthorized } from '../../common/errors/AppError';
import {
  createTicketType,
  listManagedSites,
  listOperatorScans,
  listTicketTypes,
  updateManagedSite,
  updateTicketType,
} from './operator.service';
import type { operatorScanQuery } from './operator.schemas';

function requireUser(req: Request) {
  if (!req.user) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  return req.user;
}

export const mySites = asyncHandler(async (req: Request, res: Response) => {
  res.json({ data: await listManagedSites(requireUser(req)) });
});

export const editSite = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({
    data: await updateManagedSite(user, req.params.id as unknown as bigint, req.body),
  });
});

export const siteTicketTypes = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({
    data: await listTicketTypes(user, req.params.id as unknown as bigint),
  });
});

export const addTicketType = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.status(201).json({
    data: await createTicketType(user, req.params.id as unknown as bigint, req.body),
  });
});

export const editTicketType = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({
    data: await updateTicketType(user, req.params.id as unknown as bigint, req.body),
  });
});

export const scanLog = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json(
    await listOperatorScans(
      user,
      req.query as unknown as z.infer<typeof operatorScanQuery>,
      parsePagination(req),
    ),
  );
});
