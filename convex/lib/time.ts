/** Time helpers. Convex documents store epoch milliseconds. */
export const DAY_MS = 86_400_000;

export function now(): number {
  return Date.now();
}

export function iso(ms: number | null | undefined): string | null {
  if (ms === null || ms === undefined) return null;
  return new Date(ms).toISOString();
}

export function isoRequired(ms: number): string {
  return new Date(ms).toISOString();
}

export function startOfUtcDay(ms = Date.now()): number {
  const d = new Date(ms);
  return Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate());
}

/** Parses a YYYY-MM-DD string into UTC midnight, or null when invalid. */
export function parseDateOnly(value: string): number | null {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return null;
  const ms = Date.parse(`${value}T00:00:00.000Z`);
  return Number.isNaN(ms) ? null : ms;
}

export function addDays(ms: number, days: number): number {
  return ms + days * DAY_MS;
}

export function ageDays(ms: number, from = Date.now()): number {
  return (from - ms) / DAY_MS;
}
