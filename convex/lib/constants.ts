export const XP_VALUES = {
  site_visit: 100,
  event_checkin: 80,
  trek_complete: 300,
  gem_approved: 150,
  package_complete: 250,
  review: 20,
} as const;

export type XpType = keyof typeof XP_VALUES;

export const SAARC_COUNTRIES = ["AF", "BD", "BT", "IN", "LK", "MV", "PK"] as const;
export type TicketCategory = "nepali" | "saarc" | "foreign";

export function ticketCategoryFor(countryCode: string): TicketCategory {
  const code = (countryCode ?? "").toUpperCase();
  if (code === "NP") return "nepali";
  if ((SAARC_COUNTRIES as readonly string[]).includes(code)) return "saarc";
  return "foreign";
}

export const MAX_PAGE_SIZE = 50;
export const DEFAULT_PAGE_SIZE = 20;

/** Daily XP cap used by the original xp.rules helper. */
export const DAILY_XP_CAP = 1_000;
