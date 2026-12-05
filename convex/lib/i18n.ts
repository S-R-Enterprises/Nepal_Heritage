export type AppLanguage = "en" | "ne";

export function languageFrom(headers: Record<string, string> | undefined | null): AppLanguage {
  const header = (headers?.["accept-language"] ?? "").toLowerCase();
  return header.startsWith("ne") || header.includes(",ne") ? "ne" : "en";
}

export function localized(
  lang: AppLanguage,
  english: string | null | undefined,
  nepali: string | null | undefined,
): string {
  if (lang === "ne" && nepali) return nepali;
  return english ?? nepali ?? "";
}
