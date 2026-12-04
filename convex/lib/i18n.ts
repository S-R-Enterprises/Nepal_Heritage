export type Lang = "en" | "ne";

export function langFrom(header: string | null | undefined): Lang {
  if (!header) return "en";
  return header.toLowerCase().startsWith("ne") ? "ne" : "en";
}

export function localized(
  lang: Lang,
  en: string,
  ne?: string | null,
): string {
  return lang === "ne" && ne && ne.trim() ? ne : en;
}
