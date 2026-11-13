import type { NextFunction, Request, Response } from 'express';
import type { UserRole } from '@prisma/client';
import { forbidden, unauthorized } from '../errors/AppError';

const RANK: Record<UserRole, number> = { traveler: 1, operator: 2, admin: 3 };

/** Allows the named roles. An admin is always allowed when operator is required. */
export function requireRole(...roles: UserRole[]) {
  return (req: Request, _res: Response, next: NextFunction) => {
    if (!req.user) return next(unauthorized('UNAUTHENTICATED', 'Sign in to continue.'));

    const required = Math.min(...roles.map((role) => RANK[role]));
    if (RANK[req.user.role] < required) {
      return next(forbidden('FORBIDDEN', 'You do not have permission to do that.'));
    }
    return next();
  };
}

export function isAdmin(req: Request): boolean {
  return req.user?.role === 'admin';
}
