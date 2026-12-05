import { ConvexError } from "convex/values";

/** REST error shape shared by every Convex handler. */
export class ApiError extends Error {
  readonly status: number;
  readonly code: string;
  readonly details?: unknown;

  constructor(status: number, code: string, message: string, details?: unknown) {
    super(message);
    this.name = "ApiError";
    this.status = status;
    this.code = code;
    this.details = details;
  }
}

export const badRequest = (code: string, message: string, details?: unknown) =>
  new ApiError(400, code, message, details);
export const unauthorized = (code: string, message: string) => new ApiError(401, code, message);
export const forbidden = (code: string, message: string) => new ApiError(403, code, message);
export const notFound = (code: string, message: string) => new ApiError(404, code, message);
export const conflict = (code: string, message: string, details?: unknown) =>
  new ApiError(409, code, message, details);
export const serviceUnavailable = (code: string, message: string) =>
  new ApiError(503, code, message);

/** A handler result that the HTTP action can serialise as-is. */
export interface RestResult {
  status: number;
  body: unknown;
  contentType?: string;
  headers?: Record<string, string>;
}

export function ok(body: unknown, status = 200): RestResult {
  return { status, body };
}

export function created(body: unknown): RestResult {
  return { status: 201, body };
}

export function noContent(): RestResult {
  return { status: 204, body: null };
}

export function html(body: string): RestResult {
  return { status: 200, body, contentType: "text/html; charset=utf-8" };
}

/**
 * Errors thrown inside an internal mutation do not keep their class when they
 * cross back to an action. `ConvexError` carries a plain payload, so gateway
 * helpers can rebuild the original status/code on the other side.
 */
export function convexApiError(error: unknown): Error {
  if (error instanceof ApiError) {
    return new ConvexError({
      nepalHeritageApi: true,
      status: error.status,
      code: error.code,
      message: error.message,
      ...(error.details === undefined ? {} : { details: error.details as never }),
    });
  }
  return error instanceof Error ? error : new Error(String(error));
}

/** Rebuilds an API error that crossed the action boundary, when possible. */
export function errorFromAction(error: unknown): unknown {
  const data = (error as { data?: unknown } | null)?.data;
  if (data && typeof data === "object") {
    const payload = data as {
      nepalHeritageApi?: boolean;
      status?: number;
      code?: string;
      message?: string;
      details?: unknown;
    };
    if (payload.nepalHeritageApi === true && typeof payload.status === "number") {
      return new ApiError(
        payload.status,
        payload.code ?? "INTERNAL_ERROR",
        payload.message ?? "Something went wrong. Please try again.",
        payload.details,
      );
    }
  }
  return error;
}

/** Wraps an internal handler so its ApiError survives a runMutation call. */
export async function guard<T>(fn: () => Promise<T>): Promise<T> {
  try {
    return await fn();
  } catch (error) {
    throw convexApiError(error);
  }
}

export function errorResult(error: unknown): RestResult {
  if (error instanceof ApiError) {
    return {
      status: error.status,
      body: {
        error: {
          code: error.code,
          message: error.message,
          ...(error.details === undefined ? {} : { details: error.details }),
        },
      },
    };
  }
  const message = error instanceof Error ? error.message : String(error);
  return {
    status: 500,
    body: { error: { code: "INTERNAL_ERROR", message: "Something went wrong. Please try again.", details: message } },
  };
}
