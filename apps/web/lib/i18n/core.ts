// Labels for the three interface languages. The interface language is a setting; it never changes
// because of what a person types, and it does not control which language they may ask in.

import messages from "./messages.json";

export const LOCALES = ["en", "hi", "hg"] as const;
export type Locale = (typeof LOCALES)[number];

export const LOCALE_NAMES: Record<Locale, string> = {
  en: "English",
  hi: "हिन्दी",
  hg: "Hinglish",
};

/** `lang` attribute and number/date formatting locale. */
export const HTML_LANG: Record<Locale, string> = { en: "en", hi: "hi", hg: "hi-Latn" };
export const INTL_LOCALE: Record<Locale, string> = { en: "en-IN", hi: "hi-IN", hg: "en-IN" };

/** The backend's stored values for the same choice. */
export const SERVER_LOCALE: Record<Locale, "en" | "hi" | "hinglish"> = {
  en: "en",
  hi: "hi",
  hg: "hinglish",
};
export const LOCALE_COOKIE = "pj_locale";

export function parseLocale(value: string | undefined | null): Locale {
  if (value === "hi") return "hi";
  if (value === "hg" || value === "hinglish") return "hg";
  return "en";
}

const table = messages as unknown as Record<string, [string, string, string]>;

export type Vars = Record<string, string | number>;

export function translate(locale: Locale, key: string, vars?: Vars): string {
  const row = table[key];
  const text = row ? row[LOCALES.indexOf(locale)] : undefined;
  if (text === undefined) return key;
  if (!vars) return text;
  return text.replace(/\{([a-z]+)\}/g, (all, name: string) => String(vars[name] ?? all));
}

export function hasMessage(key: string): boolean {
  return key in table;
}

function prettify(id: string): string {
  return id
    .split("_")
    .map((w) => w.charAt(0).toUpperCase() + w.slice(1))
    .join(" ");
}

/** An astrology term by the engine's identifier; an unknown identifier is shown as written. */
export function termName(locale: Locale, id: string | null | undefined, group = "term"): string {
  if (!id) return "—";
  const key = `${group}.${id}`;
  return hasMessage(key) ? translate(locale, key) : prettify(id);
}
