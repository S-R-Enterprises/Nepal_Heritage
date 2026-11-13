import { Router } from 'express';
import { validate } from '../../common/middleware/validate';
import { routeDetail, routes } from './treks.controller';
import { routeIdParams, routeListQuery } from './treks.schemas';

export const treksRoutes = Router();

treksRoutes.get('/routes', validate(routeListQuery, 'query'), routes);
treksRoutes.get('/routes/:id', validate(routeIdParams, 'params'), routeDetail);
