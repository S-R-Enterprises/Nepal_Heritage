import { Router } from 'express';
import { validate } from '../../common/middleware/validate';
import { eventDetail, events } from './events.controller';
import { eventIdParams, eventListQuery } from './events.schemas';

export const eventsRoutes = Router();

eventsRoutes.get('/events', validate(eventListQuery, 'query'), events);
eventsRoutes.get('/events/:id', validate(eventIdParams, 'params'), eventDetail);
