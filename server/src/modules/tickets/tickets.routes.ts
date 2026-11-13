import { Router } from 'express';
import { validate } from '../../common/middleware/validate';
import { ticketDetail } from './tickets.controller';
import { ticketIdParams } from './tickets.schemas';

export const ticketsRoutes = Router();

ticketsRoutes.get('/tickets/:id', validate(ticketIdParams, 'params'), ticketDetail);
