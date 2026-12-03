import { Router } from 'express';
import { requireRole } from '../../common/middleware/requireRole';
import { validate } from '../../common/middleware/validate';
import {
  auditLogs,
  bookings,
  decideGem,
  editEvent,
  events,
  gems,
  hotels,
  refund,
  setHotelVerification,
  setUserRole,
  sites,
  summary,
  updateSitePhotos,
  users,
} from './admin.controller';
import {
  adminAuditQuery,
  adminBookingIdParams,
  adminBookingQuery,
  adminEventIdParams,
  adminEventQuery,
  adminGemIdParams,
  adminGemQuery,
  adminHotelIdParams,
  adminHotelQuery,
  adminSiteIdParams,
  adminSiteQuery,
  adminUserIdParams,
  adminUserQuery,
  assignRoleSchema,
  refundBookingSchema,
  replaceSitePhotosSchema,
  reviewGemSchema,
  updateEventSchema,
  verifyHotelSchema,
} from './admin.schemas';

export const adminRoutes = Router();

adminRoutes.use(requireRole('admin'));

adminRoutes.get('/admin/summary', summary);

adminRoutes.get('/admin/gems', validate(adminGemQuery, 'query'), gems);
adminRoutes.patch(
  '/admin/gems/:id',
  validate(adminGemIdParams, 'params'),
  validate(reviewGemSchema),
  decideGem,
);

adminRoutes.get('/admin/bookings', validate(adminBookingQuery, 'query'), bookings);
adminRoutes.post(
  '/admin/bookings/:id/refund',
  validate(adminBookingIdParams, 'params'),
  validate(refundBookingSchema),
  refund,
);

adminRoutes.get('/admin/users', validate(adminUserQuery, 'query'), users);
adminRoutes.patch(
  '/admin/users/:id/role',
  validate(adminUserIdParams, 'params'),
  validate(assignRoleSchema),
  setUserRole,
);

adminRoutes.get('/admin/hotels', validate(adminHotelQuery, 'query'), hotels);
adminRoutes.patch(
  '/admin/hotels/:id/verify',
  validate(adminHotelIdParams, 'params'),
  validate(verifyHotelSchema),
  setHotelVerification,
);

adminRoutes.get('/admin/sites', validate(adminSiteQuery, 'query'), sites);
adminRoutes.patch(
  '/admin/sites/:id/photos',
  validate(adminSiteIdParams, 'params'),
  validate(replaceSitePhotosSchema),
  updateSitePhotos,
);

adminRoutes.get('/admin/events', validate(adminEventQuery, 'query'), events);
adminRoutes.patch(
  '/admin/events/:id',
  validate(adminEventIdParams, 'params'),
  validate(updateEventSchema),
  editEvent,
);

adminRoutes.get('/admin/audit-logs', validate(adminAuditQuery, 'query'), auditLogs);
