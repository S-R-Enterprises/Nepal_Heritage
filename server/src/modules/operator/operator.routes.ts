import { Router } from 'express';
import { requireRole } from '../../common/middleware/requireRole';
import { validate } from '../../common/middleware/validate';
import {
  addTicketType,
  editSite,
  editTicketType,
  mySites,
  scanLog,
  siteTicketTypes,
} from './operator.controller';
import {
  createTicketTypeSchema,
  operatorScanQuery,
  operatorSiteIdParams,
  operatorTicketTypeIdParams,
  updateOperatorSiteSchema,
  updateTicketTypeSchema,
} from './operator.schemas';

export const operatorRoutes = Router();

operatorRoutes.use(requireRole('operator'));

operatorRoutes.get('/operator/sites', mySites);
operatorRoutes.patch(
  '/operator/sites/:id',
  validate(operatorSiteIdParams, 'params'),
  validate(updateOperatorSiteSchema),
  editSite,
);
operatorRoutes.get(
  '/operator/sites/:id/ticket-types',
  validate(operatorSiteIdParams, 'params'),
  siteTicketTypes,
);
operatorRoutes.post(
  '/operator/sites/:id/ticket-types',
  validate(operatorSiteIdParams, 'params'),
  validate(createTicketTypeSchema),
  addTicketType,
);
operatorRoutes.patch(
  '/operator/ticket-types/:id',
  validate(operatorTicketTypeIdParams, 'params'),
  validate(updateTicketTypeSchema),
  editTicketType,
);
operatorRoutes.get(
  '/operator/scans',
  validate(operatorScanQuery, 'query'),
  scanLog,
);
