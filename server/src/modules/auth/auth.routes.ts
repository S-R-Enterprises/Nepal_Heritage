import { Router } from 'express';
import { verifyFirebaseToken } from '../../common/middleware/authenticate';
import { authRateLimit } from '../../common/middleware/rateLimit';
import { validate } from '../../common/middleware/validate';
import { sync } from './auth.controller';
import { syncSchema } from './auth.schemas';

export const authRoutes = Router();

authRoutes.post('/auth/sync', authRateLimit, verifyFirebaseToken, validate(syncSchema), sync);
