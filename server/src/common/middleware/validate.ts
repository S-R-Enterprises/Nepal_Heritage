import type { RequestHandler } from 'express';
import { ZodError, type ZodTypeAny } from 'zod';
import { badRequest } from '../errors/AppError';

type Source = 'body' | 'query' | 'params';

export function validate(schema: ZodTypeAny, source: Source = 'body'): RequestHandler {
  return (req, _res, next) => {
    const result = schema.safeParse(req[source]);
    if (!result.success) {
      const details = result.error.flatten();
      return next(badRequest('VALIDATION_ERROR', 'Check the request and try again.', details));
    }

    if (source === 'query') {
      Object.assign(req.query, result.data as Record<string, unknown>);
    } else {
      req[source] = result.data as never;
    }
    return next();
  };
}

export function zodDetails(error: ZodError) {
  return error.flatten();
}
