"use client";

import { useI18n } from "@/components/i18n";
import { api } from "@/lib/api/client";
import { LOCALE_NAMES, LOCALES, SERVER_LOCALE, type Locale } from "@/lib/i18n/core";

export function LanguageSelect({
  compact = false,
  persist = true,
}: {
  compact?: boolean;
  persist?: boolean;
}) {
  const { locale, setLocale, t } = useI18n();
  const change = (next: Locale) => {
    setLocale(next);
    // Saved with the account when signed in; the cookie covers the public pages.
    if (persist) {
      api("users/me", { method: "PATCH", body: { locale: SERVER_LOCALE[next] } }).catch(
        () => undefined,
      );
    }
  };
  return (
    <label className="flex items-center gap-2 text-sm">
      <span className={compact ? "sr-only" : "font-medium"}>{t("lang.label")}</span>
      <select
        value={locale}
        onChange={(e) => change(e.target.value as Locale)}
        className="min-h-11 rounded-control border border-line bg-surface px-2"
      >
        {LOCALES.map((value) => (
          <option key={value} value={value} lang={value === "hi" ? "hi" : "en"}>
            {LOCALE_NAMES[value]}
          </option>
        ))}
      </select>
    </label>
  );
}
