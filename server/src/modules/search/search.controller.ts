import type { Request, Response } from 'express';
import type { z } from 'zod';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { languageFrom } from '../../common/utils/i18n';
import { search } from './search.service';
import type { searchQuery } from './search.schemas';

export const searchAll = asyncHandler(async (req: Request, res: Response) => {
  res.json(
    await search(languageFrom(req), req.query as unknown as z.infer<typeof searchQuery>),
  );
});
