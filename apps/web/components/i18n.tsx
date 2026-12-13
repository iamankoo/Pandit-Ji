"use client";

import { createContext, useCallback, useContext, useMemo, useState, type ReactNode } from "react";

import {
  HTML_LANG,
  LOCALE_COOKIE,
  termName,
  translate,
  type Locale,
  type Vars,
} from "@/lib/i18n/core";

interface I18n {
  locale: Locale;
  t: (key: string, vars?: Vars) => string;
  term: (id: string | null | undefined, group?: string) => string;
  setLocale: (locale: Locale) => void;
}

const Context = createContext<I18n | null>(null);

export function I18nProvider({ initial, children }: { initial: Locale; children: ReactNode }) {
  const [locale, setState] = useState<Locale>(initial);
  const setLocale = useCallback((next: Locale) => {
    setState(next);
    document.documentElement.lang = HTML_LANG[next];
    document.cookie = `${LOCALE_COOKIE}=${next}; path=/; max-age=31536000; samesite=lax`;
  }, []);
  const value = useMemo<I18n>(
    () => ({
      locale,
      setLocale,
      t: (key, vars) => translate(locale, key, vars),
      term: (id, group) => termName(locale, id, group),
    }),
    [locale, setLocale],
  );
  return <Context.Provider value={value}>{children}</Context.Provider>;
}

export function useI18n(): I18n {
  const value = useContext(Context);
  if (!value) throw new Error("useI18n needs an I18nProvider");
  return value;
}
