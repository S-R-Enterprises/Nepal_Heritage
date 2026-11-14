import type { Request, Response } from 'express';
import type { z } from 'zod';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { languageFrom } from '../../common/utils/i18n';
import { unauthorized } from '../../common/errors/AppError';
import type { scanTicketSchema } from './tickets.schemas';
import { getTicket, scanTicket } from './tickets.service';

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

export const scan = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  const { qrToken } = req.body as z.infer<typeof scanTicketSchema>;
  res.json({ data: await scanTicket(req.user, qrToken) });
});
