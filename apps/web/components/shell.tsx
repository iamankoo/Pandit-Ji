"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useState, type ReactNode } from "react";

import { useI18n } from "@/components/i18n";
import { LanguageSelect } from "@/components/language-select";
import { Alert, Button } from "@/components/ui";

export const NAV: [href: string, key: string, icon: string][] = [
  ["/app", "nav.home", "⌂"],
  ["/app/kundli", "nav.kundli", "◇"],
  ["/app/chat", "nav.chat", "✎"],
  ["/app/panchang", "nav.panchang", "☾"],
  ["/app/dasha", "nav.dasha", "◷"],
  ["/app/transits", "nav.transits", "↻"],
  ["/app/timeline", "nav.timeline", "┃"],
  ["/app/life", "nav.life", "❖"],
  ["/app/compatibility", "nav.compatibility", "∞"],
  ["/app/muhurta", "nav.muhurta", "✦"],
  ["/app/reports", "nav.reports", "▤"],
  ["/app/numerology", "nav.numerology", "#"],
  ["/app/remedies", "nav.remedies", "❀"],
  ["/app/profiles", "nav.profiles", "☺"],
  ["/app/memory", "nav.memory", "✚"],
  ["/app/notifications", "nav.notifications", "◔"],
  ["/app/account", "nav.account", "⚙"],
];

/** The four destinations shown in the bottom bar on small screens. */
const PRIMARY = NAV.slice(0, 4);

export async function signOut(): Promise<void> {
  await fetch("/api/auth/logout", { method: "POST" }).catch(() => undefined);
  window.sessionStorage.clear();
  // eslint-disable-next-line @next/next/no-location-assign-relative-destination -- a full navigation: sign-in and sign-out leave the app
  window.location.assign("/");
}

function useOnline(): boolean {
  const [online, setOnline] = useState(true);
  useEffect(() => {
    const update = () => setOnline(navigator.onLine);
    update();
    window.addEventListener("online", update);
    window.addEventListener("offline", update);
    return () => {
      window.removeEventListener("online", update);
      window.removeEventListener("offline", update);
    };
  }, []);
  return online;
}

export function AppShell({ children }: { children: ReactNode }) {
  const { t } = useI18n();
  const pathname = usePathname();
  const online = useOnline();
  const [menuFor, setMenuFor] = useState<string | null>(null);
  const open = menuFor === pathname; // the menu closes by itself on navigation
  const active = (href: string) =>
    href === "/app" ? pathname === href : pathname === href || pathname.startsWith(`${href}/`);

  const link = ([href, key, icon]: (typeof NAV)[number], compact = false) => (
    <Link
      key={href}
      href={href}
      aria-current={active(href) ? "page" : undefined}
      className={`flex min-h-11 items-center rounded-control ${
        compact
          ? "flex-1 flex-col justify-center gap-0 px-1 py-1 text-center text-xs"
          : "gap-3 px-3"
      } ${active(href) ? "bg-surface-2 font-semibold text-primary" : "text-ink hover:bg-surface-2"}`}
    >
      <span aria-hidden="true" className="text-lg leading-none">
        {icon}
      </span>
      <span>{t(key)}</span>
    </Link>
  );

  return (
    <div className="min-h-screen lg:flex">
      <a
        href="#content"
        className="sr-only focus:not-sr-only focus:absolute focus:left-2 focus:top-2 focus:z-50 focus:rounded-control focus:bg-surface focus:px-3 focus:py-2"
      >
        {t("nav.skip")}
      </a>
      <aside className="hidden w-64 shrink-0 border-r border-line bg-surface lg:block">
        <div className="sticky top-0 flex h-screen flex-col gap-1 overflow-y-auto p-3">
          <p className="flex items-center gap-2 px-3 py-2 font-display text-xl font-semibold text-primary">
            {/* eslint-disable-next-line @next/next/no-img-element -- a small local decoration */}
            <img src="/wheel.png" alt="" width={32} height={32} />
            {t("app.name")}
          </p>
          <nav aria-label={t("nav.main")} className="flex flex-col gap-0.5">
            {NAV.map((item) => link(item))}
          </nav>
        </div>
      </aside>

      <div className="min-w-0 flex-1">
        <header className="flex flex-wrap items-center justify-between gap-2 border-b border-line bg-surface px-4 py-2">
          <Link href="/app" className="font-display text-lg font-semibold lg:invisible">
            {t("app.name")}
          </Link>
          <div className="flex items-center gap-2">
            <LanguageSelect compact />
            <Button variant="ghost" onClick={signOut}>
              {t("auth.signOut")}
            </Button>
          </div>
        </header>
        {!online ? (
          <div className="px-4 pt-3">
            <Alert tone="warn">{t("state.offline")}</Alert>
          </div>
        ) : null}
        <main id="content" className="mx-auto w-full max-w-5xl px-4 py-5 pb-28 sm:px-6 lg:pb-10">
          {children}
        </main>
      </div>

      {open ? (
        <nav
          aria-label={t("nav.menu")}
          className="fixed inset-x-0 bottom-[4.25rem] z-40 max-h-[70vh] overflow-y-auto border-t border-line bg-surface p-3 shadow-card lg:hidden"
        >
          <div className="grid grid-cols-2 gap-1 sm:grid-cols-3">
            {NAV.slice(4).map((item) => link(item))}
          </div>
        </nav>
      ) : null}
      <div className="fixed inset-x-0 bottom-0 z-40 flex gap-1 border-t border-line bg-surface px-2 py-1 lg:hidden">
        <nav aria-label={t("nav.quick")} className="flex flex-[4] gap-1">
          {PRIMARY.map((item) => link(item, true))}
        </nav>
        <button
          type="button"
          aria-expanded={open}
          onClick={() => setMenuFor(open ? null : pathname)}
          className="flex min-h-11 flex-1 flex-col items-center justify-center text-xs"
        >
          <span aria-hidden="true" className="text-lg leading-none">
            ≡
          </span>
          {t("nav.more")}
        </button>
      </div>
    </div>
  );
}
