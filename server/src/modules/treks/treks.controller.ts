import type { Request, Response } from 'express';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { parsePagination } from '../../common/utils/pagination';
import { languageFrom } from '../../common/utils/i18n';
import { getRoute, listRoutes } from './treks.service';

export const routes = asyncHandler(async (req: Request, res: Response) => {
  const pagination = parsePagination(req);
  res.json(await listRoutes(languageFrom(req), req.query, pagination));
});

export const routeDetail = asyncHandler(async (req: Request, res: Response) => {
  res.json({ data: await getRoute(req.params.id as unknown as bigint, languageFrom(req)) });
});
