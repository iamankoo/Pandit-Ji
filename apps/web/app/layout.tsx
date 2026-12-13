import type { Metadata, Viewport } from "next";
import { cookies } from "next/headers";
import type { ReactNode } from "react";

import "./globals.css";

import { I18nProvider } from "@/components/i18n";
import { HTML_LANG, LOCALE_COOKIE, parseLocale } from "@/lib/i18n/core";

export const metadata: Metadata = {
  title: "Pandit Ji",
  description: "Astrology with calculations you can inspect.",
};

export const viewport: Viewport = { width: "device-width", initialScale: 1 };

export default async function RootLayout({ children }: { children: ReactNode }) {
  const locale = parseLocale((await cookies()).get(LOCALE_COOKIE)?.value);
  return (
    <html lang={HTML_LANG[locale]}>
      <body>
        <I18nProvider initial={locale}>{children}</I18nProvider>
      </body>
    </html>
  );
}
