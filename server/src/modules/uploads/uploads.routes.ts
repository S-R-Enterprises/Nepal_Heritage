import { Router } from 'express';
import { validate } from '../../common/middleware/validate';
import { upload } from './uploads.controller';
import { uploadSchema } from './uploads.schemas';

export const uploadsRoutes = Router();

uploadsRoutes.post('/uploads', validate(uploadSchema), upload);
