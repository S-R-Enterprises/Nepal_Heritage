import type { Request } from 'express';

export type AppLanguage = 'en' | 'ne';

export function languageFrom(req: Request): AppLanguage {
  const header = req.header('accept-language')?.toLowerCase() ?? '';
  return header.startsWith('ne') || header.includes(',ne') ? 'ne' : 'en';
}

export function localized(
  lang: AppLanguage,
  english: string | null | undefined,
  nepali: string | null | undefined,
): string {
  if (lang === 'ne' && nepali) return nepali;
  return english ?? nepali ?? '';
}
