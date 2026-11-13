import { Router } from 'express';
import { requireRole } from '../../common/middleware/requireRole';
import { validate } from '../../common/middleware/validate';
import { scan, ticketDetail } from './tickets.controller';
import { scanTicketSchema, ticketIdParams } from './tickets.schemas';

export const ticketsRoutes = Router();

ticketsRoutes.get('/tickets/:id', validate(ticketIdParams, 'params'), ticketDetail);
ticketsRoutes.post(
  '/tickets/scan',
  requireRole('operator'),
  validate(scanTicketSchema),
  scan,
);
