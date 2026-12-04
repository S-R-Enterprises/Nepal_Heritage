export const XP_VALUES = {
  site_visit: 100,
  event_checkin: 80,
  trek_complete: 300,
  gem_approved: 150,
  package_complete: 250,
  review: 20,
} as const;

export const SAARC_COUNTRIES = new Set([
  "AF",
  "BD",
  "BT",
  "IN",
  "LK",
  "MV",
  "PK",
]);

export type TicketCategory = "nepali" | "saarc" | "foreign";

export function ticketCategoryFor(countryCode: string): TicketCategory {
  const code = countryCode.trim().toUpperCase();
  if (code === "NP") return "nepali";
  if (SAARC_COUNTRIES.has(code)) return "saarc";
  return "foreign";
}

export const MAX_PAGE_SIZE = 50;
export const DEFAULT_PAGE_SIZE = 20;

export function parsePagination(query: Record<string, unknown>): {
  page: number;
  pageSize: number;
  skip: number;
  take: number;
} {
  const rawPage = Number(query.page);
  const rawSize = Number(query.pageSize);
  const page = Number.isFinite(rawPage) && rawPage >= 1 ? Math.floor(rawPage) : 1;
  const pageSize =
    Number.isFinite(rawSize) && rawSize >= 1
      ? Math.min(Math.floor(rawSize), MAX_PAGE_SIZE)
      : DEFAULT_PAGE_SIZE;
  return { page, pageSize, skip: (page - 1) * pageSize, take: pageSize };
}

export const MAX_ADVANCE_DAYS = 90;
export const HOLD_MINUTES = 15;
export const DAILY_XP_CAP = 1000;
