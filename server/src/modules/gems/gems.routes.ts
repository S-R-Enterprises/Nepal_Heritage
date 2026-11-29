import { Router } from 'express';
import { validate } from '../../common/middleware/validate';
import { gemCreateRateLimit, gemUploadRateLimit } from '../../common/middleware/rateLimit';
import {
  gemDetail,
  gems,
  gemUploadSlots,
  mineGemList,
  myGemList,
  submitGem,
  withdrawGem,
} from './gems.controller';
import { createGemSchema, gemIdParams, gemListQuery, gemUploadsSchema } from './gems.schemas';

export const gemsRoutes = Router();

gemsRoutes.get('/gems', validate(gemListQuery, 'query'), gems);
// Specific paths must precede /gems/:id.
gemsRoutes.post(
  '/gems/uploads',
  gemUploadRateLimit,
  validate(gemUploadsSchema),
  gemUploadSlots,
);
gemsRoutes.get('/gems/mine', mineGemList);
gemsRoutes.get('/gems/:id', validate(gemIdParams, 'params'), gemDetail);
gemsRoutes.delete('/gems/:id', validate(gemIdParams, 'params'), withdrawGem);
gemsRoutes.post('/gems', gemCreateRateLimit, validate(createGemSchema), submitGem);
gemsRoutes.get('/me/gems', myGemList);
