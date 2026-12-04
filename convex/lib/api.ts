export type ApiResult = { status: number; body: unknown };

export function ok(data: unknown, status = 200): ApiResult {
  return { status, body: { data } };
}

/** Response with no `data` wrapper (health, social, leaderboard). */
export function raw(body: unknown, status = 200): ApiResult {
  return { status, body };
}

export function fail(
  status: number,
  code: string,
  message: string,
  details?: unknown,
): ApiResult {
  const error: Record<string, unknown> = { code, message };
  if (details !== undefined) error.details = details;
  return { status, body: { error } };
}

export function paged(
  data: unknown[],
  page: number,
  pageSize: number,
  total: number,
): ApiResult {
  return { status: 200, body: { data, page, pageSize, total } };
}

export function noContent(): ApiResult {
  return { status: 204, body: null };
}

export function validationError(
  message: string,
  fieldErrors: Record<string, string[]> = {},
): ApiResult {
  return fail(400, "VALIDATION_ERROR", message, {
    formErrors: [],
    fieldErrors,
  });
}

export function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

export function readString(value: unknown): string | undefined {
  return typeof value === "string" ? value : undefined;
}

export function readNumber(value: unknown): number | undefined {
  if (typeof value === "number" && Number.isFinite(value)) return value;
  if (typeof value === "string" && value.trim() !== "") {
    const parsed = Number(value);
    if (Number.isFinite(parsed)) return parsed;
  }
  return undefined;
}

export function readBoolean(value: unknown): boolean | undefined {
  if (typeof value === "boolean") return value;
  if (value === "true") return true;
  if (value === "false") return false;
  return undefined;
}

export function readStringArray(value: unknown): string[] | undefined {
  if (!Array.isArray(value)) return undefined;
  return value.filter((item): item is string => typeof item === "string");
}
