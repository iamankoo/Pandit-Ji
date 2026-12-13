import { INTL_LOCALE, type Locale } from "@/lib/i18n/core";

export function formatDate(locale: Locale, value: string, timeZone?: string): string {
  return new Intl.DateTimeFormat(INTL_LOCALE[locale], {
    day: "numeric",
    month: "short",
    year: "numeric",
    timeZone,
  }).format(new Date(value.length === 10 ? `${value}T12:00:00Z` : value));
}

export function formatTime(locale: Locale, value: string, timeZone?: string): string {
  return new Intl.DateTimeFormat(INTL_LOCALE[locale], {
    hour: "numeric",
    minute: "2-digit",
    timeZone,
  }).format(new Date(value));
}

export function formatDateTime(locale: Locale, value: string, timeZone?: string): string {
  return `${formatDate(locale, value, timeZone)}, ${formatTime(locale, value, timeZone)}`;
}

/** 14.5 -> 14°30′ (rounded down, so a value never appears to cross into the next sign). */
export function formatDegree(value: number): string {
  const degrees = Math.floor(value);
  const minutes = Math.floor((value - degrees) * 60);
  return `${degrees}°${String(minutes).padStart(2, "0")}′`;
}

/** Today's calendar date in a time zone, as YYYY-MM-DD. */
export function todayIn(timeZone: string, now: Date = new Date()): string {
  return new Intl.DateTimeFormat("en-CA", { timeZone }).format(now);
}

export function downloadJson(name: string, data: unknown): void {
  const url = URL.createObjectURL(
    new Blob([JSON.stringify(data, null, 2)], { type: "application/json" }),
  );
  const link = document.createElement("a");
  link.href = url;
  link.download = name;
  link.click();
  URL.revokeObjectURL(url);
}
