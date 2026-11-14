import { Router } from 'express';
import { readIdempotencyKey } from '../../common/middleware/idempotency';
import { validate } from '../../common/middleware/validate';
import { cancel, create, detail, mine } from './bookings.controller';
import { bookingIdParams, bookingListQuery, createBookingSchema } from './bookings.schemas';

export const bookingsRoutes = Router();

bookingsRoutes.post(
  '/bookings',
  readIdempotencyKey,
  validate(createBookingSchema),
  create,
);
bookingsRoutes.get('/me/bookings', validate(bookingListQuery, 'query'), mine);
bookingsRoutes.get('/bookings/:id', validate(bookingIdParams, 'params'), detail);
bookingsRoutes.post(
  '/bookings/:id/cancel',
  validate(bookingIdParams, 'params'),
  cancel,
);
