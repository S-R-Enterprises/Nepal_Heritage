import { Router } from 'express';
import { validate } from '../../common/middleware/validate';
import { hotels, siteDetail, sites, ticketTypes } from './sites.controller';
import { siteIdParams, siteListQuery } from './sites.schemas';

export const sitesRoutes = Router();

sitesRoutes.get('/sites', validate(siteListQuery, 'query'), sites);
sitesRoutes.get('/sites/:id', validate(siteIdParams, 'params'), siteDetail);
sitesRoutes.get('/sites/:id/ticket-types', validate(siteIdParams, 'params'), ticketTypes);
sitesRoutes.get('/sites/:id/hotels', validate(siteIdParams, 'params'), hotels);
