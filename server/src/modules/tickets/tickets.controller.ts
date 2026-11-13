import type { Request, Response } from 'express';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { languageFrom } from '../../common/utils/i18n';
import { unauthorized } from '../../common/errors/AppError';
import { getTicket } from './tickets.service';

export const ticketDetail = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  res.json({
    data: await getTicket(
      req.user.id,
      req.params.id as unknown as bigint,
      languageFrom(req),
    ),
  });
});
