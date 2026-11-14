import type { Request, Response } from 'express';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { parsePagination } from '../../common/utils/pagination';
import { languageFrom } from '../../common/utils/i18n';
import { unauthorized } from '../../common/errors/AppError';
import { getSite, getSiteHotels, getSiteTicketTypes, listSites } from './sites.service';

function requireUser(req: Request) {
  if (!req.user) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  return req.user;
}

export const sites = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  const pagination = parsePagination(req);
  res.json(await listSites(user.countryCode, languageFrom(req), req.query, pagination));
});

export const siteDetail = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({
    data: await getSite(req.params.id as unknown as bigint, user.countryCode, languageFrom(req)),
  });
});

export const ticketTypes = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({
    data: await getSiteTicketTypes(req.params.id as unknown as bigint, user.countryCode),
  });
});

export const hotels = asyncHandler(async (req: Request, res: Response) => {
  requireUser(req);
  res.json({ data: await getSiteHotels(req.params.id as unknown as bigint) });
});
