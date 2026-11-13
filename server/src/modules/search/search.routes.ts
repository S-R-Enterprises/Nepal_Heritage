import { Router } from 'express';
import { validate } from '../../common/middleware/validate';
import { searchAll } from './search.controller';
import { searchQuery } from './search.schemas';

export const searchRoutes = Router();

searchRoutes.get('/search', validate(searchQuery, 'query'), searchAll);
