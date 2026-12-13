"use client";

import Link from "next/link";
import { useEffect, useState } from "react";

import { useI18n } from "@/components/i18n";
import { LanguageSelect } from "@/components/language-select";
import { Alert, buttonClass, Card } from "@/components/ui";

export default function LandingPage() {
  const { t } = useI18n();
  const [signInFailed, setSignInFailed] = useState(false);
  useEffect(() => {
    // eslint-disable-next-line react-hooks/set-state-in-effect -- reading the URL after mount
    setSignInFailed(new URLSearchParams(window.location.search).get("signin") === "failed");
  }, []);

  return (
    <div className="mx-auto max-w-5xl px-4 py-4 sm:px-6">
      <header className="flex flex-wrap items-center justify-between gap-3">
        <p className="flex items-center gap-2 font-display text-xl font-semibold text-primary">
          {/* eslint-disable-next-line @next/next/no-img-element -- a small local decoration */}
          <img src="/wheel.png" alt="" width={40} height={40} />
          {t("app.name")}
        </p>
        <div className="flex flex-wrap items-center gap-2">
          <LanguageSelect compact persist={false} />
          <a href="/api/auth/login" className={buttonClass("secondary")}>
            {t("auth.signIn")}
          </a>
        </div>
      </header>
      <main>
        {signInFailed ? (
          <div className="mt-4">
            <Alert tone="error">{t("auth.failed")}</Alert>
          </div>
        ) : null}
        <section className="py-10 sm:py-16">
          <p className="text-accent">{t("app.tagline")}</p>
          <h1 className="mt-2 max-w-2xl text-3xl font-semibold sm:text-5xl">
            {t("landing.heroTitle")}
          </h1>
          <p className="mt-4 max-w-2xl text-lg text-muted">{t("landing.heroBody")}</p>
          <div className="mt-6 flex flex-wrap gap-3">
            <a href="/api/auth/login?register=1&returnTo=/app/onboarding" className={buttonClass()}>
              {t("auth.signUp")}
            </a>
            <a href="/api/auth/login" className={buttonClass("secondary")}>
              {t("auth.signIn")}
            </a>
          </div>
          <p className="mt-3 max-w-xl text-sm text-muted">{t("auth.note")}</p>
        </section>

        <section aria-labelledby="features">
          <h2 id="features" className="mb-3 text-2xl font-semibold">
            {t("landing.featuresTitle")}
          </h2>
          <div className="grid gap-4 sm:grid-cols-2">
            {[1, 2, 3, 4].map((n) => (
              <Card key={n} title={t(`landing.f${n}.title`)}>
                <p className="text-muted">{t(`landing.f${n}.body`)}</p>
              </Card>
            ))}
          </div>
        </section>

        <section aria-labelledby="pricing" className="mt-10">
          <h2 id="pricing" className="mb-3 text-2xl font-semibold">
            {t("landing.pricingTitle")}
          </h2>
          <Card>
            <p className="text-xl font-semibold">{t("landing.priceFree")}</p>
            <p className="mt-1 text-lg">{t("landing.priceThen")}</p>
            <p className="mt-2 text-muted">{t("landing.priceNote")}</p>
          </Card>
        </section>
      </main>
      <footer className="mt-10 flex flex-wrap gap-4 border-t border-line py-4 text-sm">
        <Link href="/privacy" className="underline">
          {t("legal.privacy")}
        </Link>
        <Link href="/legal" className="underline">
          {t("legal.terms")}
        </Link>
      </footer>
    </div>
  );
}
