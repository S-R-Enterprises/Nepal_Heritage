import type { Request, Response } from 'express';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { parsePagination } from '../../common/utils/pagination';
import { languageFrom } from '../../common/utils/i18n';
import { getEvent, listEvents } from './events.service';
import type { eventListQuery } from './events.schemas';
import type { z } from 'zod';

export const events = asyncHandler(async (req: Request, res: Response) => {
  const pagination = parsePagination(req);
  res.json(
    await listEvents(
      languageFrom(req),
      req.query as unknown as z.infer<typeof eventListQuery>,
      pagination,
    ),
  );
});

export const eventDetail = asyncHandler(async (req: Request, res: Response) => {
  res.json({ data: await getEvent(req.params.id as unknown as bigint, languageFrom(req)) });
});
