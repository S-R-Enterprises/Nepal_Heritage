export function iso(ms: number | null | undefined): string | null {
  if (ms == null) return null;
  return new Date(ms).toISOString();
}

export function dateOnly(ms: number): string {
  return new Date(ms).toISOString().slice(0, 10);
}

export function parseDateOnly(value: unknown): number | null {
  if (typeof value !== "string") return null;
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return null;
  const ms = Date.parse(`${value}T00:00:00.000Z`);
  return Number.isFinite(ms) ? ms : null;
}

export function utcMidnight(ms: number): number {
  const date = new Date(ms);
  date.setUTCHours(0, 0, 0, 0);
  return date.getTime();
}

export function startOfUtcDay(ms = Date.now()): number {
  return utcMidnight(ms);
}

export function startOfUtcMonth(ms = Date.now()): number {
  const date = new Date(ms);
  date.setUTCDate(1);
  date.setUTCHours(0, 0, 0, 0);
  return date.getTime();
}

export function daysAgo(days: number): number {
  return Date.now() - days * 86_400_000;
}

export function daysAhead(days: number): number {
  return Date.now() + days * 86_400_000;
}

export function ageDays(ms: number): number {
  return (Date.now() - ms) / 86_400_000;
}

export function formatTimeOfDay(value: string | null | undefined): string | null {
  if (!value) return null;
  return value;
}
