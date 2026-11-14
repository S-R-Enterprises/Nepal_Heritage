import type { Request, Response } from 'express';
import type { z } from 'zod';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { languageFrom } from '../../common/utils/i18n';
import { parsePagination } from '../../common/utils/pagination';
import { unauthorized } from '../../common/errors/AppError';
import {
  cancelBooking,
  createBooking,
  getBooking,
  listMyBookings,
} from './bookings.service';
import type { bookingListQuery, createBookingSchema } from './bookings.schemas';

function requireUser(req: Request) {
  if (!req.user) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  return req.user;
}

export const create = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  const result = await createBooking(
    user,
    req.body as z.infer<typeof createBookingSchema>,
    req.idempotencyKey,
  );
  res.status(result.reused ? 200 : 201).json({
    data: result.booking,
    reused: result.reused,
  });
});

export const mine = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  const pagination = parsePagination(req);
  res.json(
    await listMyBookings(
      user.id,
      req.query as unknown as z.infer<typeof bookingListQuery>,
      pagination,
      languageFrom(req),
    ),
  );
});

export const detail = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({
    data: await getBooking(user.id, req.params.id as unknown as bigint, languageFrom(req)),
  });
});

export const cancel = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({ data: await cancelBooking(user.id, req.params.id as unknown as bigint) });
});
