import type { Request, Response } from 'express';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { parsePagination } from '../../common/utils/pagination';
import { unauthorized } from '../../common/errors/AppError';
import {
  adminSummary,
  assignRole,
  listAdminBookings,
  listAdminEvents,
  listAdminHotels,
  listAdminUsers,
  listAuditLogs,
  listAdminSites,
  listGemQueue,
  refundBooking,
  replaceSitePhotos,
  reviewGem,
  updateAdminEvent,
  verifyHotel,
} from './admin.service';
import type {
  AdminAuditQueryInput,
  AdminBookingQueryInput,
  AdminEventQueryInput,
  AdminHotelQueryInput,
  AdminSiteQueryInput,
  AdminUserQueryInput,
} from './admin.schemas';

function requireUser(req: Request) {
  if (!req.user) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  return req.user;
}

export const summary = asyncHandler(async (_req: Request, res: Response) => {
  res.json({ data: await adminSummary() });
});

export const gems = asyncHandler(async (req: Request, res: Response) => {
  const query = req.query as unknown as { status: string; q?: string };
  res.json(await listGemQueue(query, parsePagination(req)));
});

export const decideGem = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({
    data: await reviewGem(user, req.params.id as unknown as bigint, req.body),
  });
});

export const bookings = asyncHandler(async (req: Request, res: Response) => {
  const query = req.query as unknown as AdminBookingQueryInput;
  res.json(await listAdminBookings(query, parsePagination(req)));
});

export const refund = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({
    data: await refundBooking(
      user,
      req.params.id as unknown as bigint,
      (req.body as { reason: string }).reason,
    ),
  });
});

export const users = asyncHandler(async (req: Request, res: Response) => {
  const query = req.query as unknown as AdminUserQueryInput;
  res.json(await listAdminUsers(query, parsePagination(req)));
});

export const setUserRole = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({
    data: await assignRole(user, req.params.id as unknown as bigint, req.body),
  });
});

export const hotels = asyncHandler(async (req: Request, res: Response) => {
  const query = req.query as unknown as AdminHotelQueryInput;
  res.json(await listAdminHotels(query, parsePagination(req)));
});

export const setHotelVerification = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({
    data: await verifyHotel(
      user,
      req.params.id as unknown as bigint,
      (req.body as { verified: boolean }).verified,
    ),
  });
});

export const events = asyncHandler(async (req: Request, res: Response) => {
  const query = req.query as unknown as AdminEventQueryInput;
  res.json(await listAdminEvents(query, parsePagination(req)));
});

export const editEvent = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({
    data: await updateAdminEvent(user, req.params.id as unknown as bigint, req.body),
  });
});

export const sites = asyncHandler(async (req: Request, res: Response) => {
  const query = req.query as unknown as AdminSiteQueryInput;
  res.json(await listAdminSites(query, parsePagination(req)));
});

export const updateSitePhotos = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({
    data: await replaceSitePhotos(
      user,
      req.params.id as unknown as bigint,
      req.body,
    ),
  });
});

export const auditLogs = asyncHandler(async (req: Request, res: Response) => {
  const query = req.query as unknown as AdminAuditQueryInput;
  res.json(await listAuditLogs(query, parsePagination(req)));
});
