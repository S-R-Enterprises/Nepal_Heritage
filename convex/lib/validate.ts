import { badRequest } from "./errors";

/**
 * Small hand-written validators. The original API used Zod; Convex functions
 * cannot install dependencies at runtime, so these keep the same error code and
 * a Zod-like `details` shape for the fields the Flutter client relies on.
 */

export type JsonObject = Record<string, unknown>;

export function asObject(value: unknown, field = "body"): JsonObject {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: [`${field} must be an object`],
      fieldErrors: {},
    });
  }
  return value as JsonObject;
}

function fail(field: string, message: string): never {
  throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
    formErrors: [],
    fieldErrors: { [field]: [message] },
  });
}

export function assertKeys(value: JsonObject, allowed: readonly string[], field = "body") {
  const unknown = Object.keys(value).filter((key) => !allowed.includes(key));
  if (unknown.length > 0) {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: [],
      fieldErrors: Object.fromEntries(unknown.map((key) => [key, ["Unrecognized key"]])),
    });
  }
  void field;
}

export function reqString(value: unknown, field: string, min = 1, max = 10_000): string {
  if (typeof value !== "string") fail(field, "Expected a string.");
  const text = value.trim();
  if (text.length < min) fail(field, `Use at least ${min} character${min === 1 ? "" : "s"}.`);
  if (text.length > max) fail(field, `Use at most ${max} characters.`);
  return text;
}

export function optString(
  value: unknown,
  field: string,
  min = 0,
  max = 10_000,
): string | undefined {
  if (value === undefined) return undefined;
  if (value === null) fail(field, "Expected a string.");
  return reqString(value, field, min, max);
}

export function reqNumber(
  value: unknown,
  field: string,
  min = -Number.MAX_VALUE,
  max = Number.MAX_VALUE,
): number {
  const num = typeof value === "string" ? Number(value) : value;
  if (typeof num !== "number" || !Number.isFinite(num)) fail(field, "Expected a number.");
  if (num < min) fail(field, `Must be at least ${min}.`);
  if (num > max) fail(field, `Must be at most ${max}.`);
  return num;
}

export function optNumber(
  value: unknown,
  field: string,
  min = -Number.MAX_VALUE,
  max = Number.MAX_VALUE,
): number | undefined {
  if (value === undefined || value === null || value === "") return undefined;
  return reqNumber(value, field, min, max);
}

export function reqInt(
  value: unknown,
  field: string,
  min = Number.MIN_SAFE_INTEGER,
  max = Number.MAX_SAFE_INTEGER,
): number {
  const num = reqNumber(value, field, min, max);
  if (!Number.isInteger(num)) fail(field, "Expected a whole number.");
  return num;
}

export function optInt(
  value: unknown,
  field: string,
  min = Number.MIN_SAFE_INTEGER,
  max = Number.MAX_SAFE_INTEGER,
): number | undefined {
  if (value === undefined || value === null || value === "") return undefined;
  return reqInt(value, field, min, max);
}

export function optBoolean(value: unknown, field: string): boolean | undefined {
  if (value === undefined) return undefined;
  if (typeof value !== "boolean") fail(field, "Expected true or false.");
  return value;
}

export function reqBoolean(value: unknown, field: string): boolean {
  if (typeof value !== "boolean") fail(field, "Expected true or false.");
  return value;
}

export function reqEnum<T extends string>(
  value: unknown,
  field: string,
  allowed: readonly T[],
): T {
  if (typeof value !== "string" || !(allowed as readonly string[]).includes(value)) {
    fail(field, `Use one of: ${allowed.join(", ")}.`);
  }
  return value as T;
}

export function optEnum<T extends string>(
  value: unknown,
  field: string,
  allowed: readonly T[],
): T | undefined {
  if (value === undefined || value === null || value === "") return undefined;
  return reqEnum(value, field, allowed);
}

export function reqArray(value: unknown, field: string, min = 0, max = 100): unknown[] {
  if (!Array.isArray(value)) fail(field, "Expected a list.");
  if (value.length < min) fail(field, `Add at least ${min} item${min === 1 ? "" : "s"}.`);
  if (value.length > max) fail(field, `Add at most ${max} items.`);
  return value;
}

/** Query values arrive as strings; this mirrors `z.coerce.number()`. */
export function queryNumber(value: unknown): number | undefined {
  if (value === undefined || value === null || value === "") return undefined;
  const num = Number(value);
  return Number.isFinite(num) ? num : undefined;
}

export function queryBoolean(value: unknown): boolean | undefined {
  if (value === "true") return true;
  if (value === "false") return false;
  return undefined;
}

export function qString(value: unknown): string | undefined {
  if (value === undefined || value === null) return undefined;
  const text = String(value).trim();
  return text === "" ? undefined : text;
}

export function requireParam(params: Record<string, string>, name: string): number {
  const raw = params[name];
  const num = Number(raw);
  if (!Number.isInteger(num) || num <= 0) {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: [],
      fieldErrors: { [name]: ["Expected a positive integer id."] },
    });
  }
  return num;
}

export function isoDateTime(value: unknown, field: string): number {
  if (typeof value !== "string" || value.length === 0) fail(field, "Expected an ISO date.");
  const ms = Date.parse(value);
  if (Number.isNaN(ms)) fail(field, "Expected an ISO date.");
  return ms;
}

export function optIsoDateTime(value: unknown, field: string): number | undefined {
  if (value === undefined || value === null || value === "") return undefined;
  return isoDateTime(value, field);
}
