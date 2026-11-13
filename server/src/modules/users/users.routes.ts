import { Router } from 'express';
import { validate } from '../../common/middleware/validate';
import { addDeviceToken, exportData, me, patchMe, removeMe } from './users.controller';
import { deviceTokenSchema, updateMeSchema } from './users.schemas';

export const usersRoutes = Router();

usersRoutes.get('/me', me);
usersRoutes.patch('/me', validate(updateMeSchema), patchMe);
usersRoutes.delete('/me', removeMe);
usersRoutes.get('/me/export', exportData);
usersRoutes.post('/me/device-tokens', validate(deviceTokenSchema), addDeviceToken);
