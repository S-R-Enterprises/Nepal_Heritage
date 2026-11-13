import { Router } from 'express';
import { validate } from '../../common/middleware/validate';
import { gemDetail, gems, myGemList, submitGem } from './gems.controller';
import { createGemSchema, gemIdParams, gemListQuery } from './gems.schemas';

export const gemsRoutes = Router();

gemsRoutes.get('/gems', validate(gemListQuery, 'query'), gems);
gemsRoutes.get('/gems/:id', validate(gemIdParams, 'params'), gemDetail);
gemsRoutes.post('/gems', validate(createGemSchema), submitGem);
gemsRoutes.get('/me/gems', myGemList);
