"use client";

import { useRouter } from "next/navigation";
import { useState, type FormEvent } from "react";

import { useApp } from "@/components/app-context";
import { useI18n } from "@/components/i18n";
import { LanguageSelect } from "@/components/language-select";
import { ProfileForm } from "@/components/profile-form";
import { Button, Card, Checkbox, ErrorState, Input, PageHeader } from "@/components/ui";
import { api } from "@/lib/api/client";
import { PRIVACY_POINTS, TERMS_POINTS } from "@/lib/policy";

const STEPS = ["onb.welcome", "onb.about", "onb.birth", "onb.consent"];

export default function OnboardingPage() {
  const { user, profiles, reloadProfiles, reloadUser, selectProfile } = useApp();
  const { t } = useI18n();
  const router = useRouter();
  const [step, setStep] = useState(0);
  const [accepted, setAccepted] = useState(false);
  const [name, setName] = useState(user.display_name ?? "");
  const [memory, setMemory] = useState(user.memory_consent);
  const [notify, setNotify] = useState(user.notification_consent);
  const [analytics, setAnalytics] = useState(user.analytics_consent);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>(null);

  const run = async (action: () => Promise<unknown>, then: () => void) => {
    setBusy(true);
    setError(null);
    try {
      await action();
      then();
    } catch (cause) {
      setError(cause);
    } finally {
      setBusy(false);
    }
  };

  const saveName = (event: FormEvent) => {
    event.preventDefault();
    void run(
      () => api("users/me", { method: "PATCH", body: { display_name: name.trim() || null } }),
      () => setStep(2),
    );
  };

  const finish = () =>
    run(
      () =>
        api("users/me/privacy", {
          method: "PUT",
          body: {
            memory_consent: memory,
            notification_consent: notify,
            analytics_consent: analytics,
          },
        }),
      () => {
        reloadUser();
        router.replace("/app");
      },
    );

  return (
    <div className="mx-auto max-w-xl">
      <PageHeader
        title={t("onb.title")}
        note={t("onb.step", { n: step + 1, total: STEPS.length })}
      />
      <Card title={t(STEPS[step]!)}>
        {step === 0 ? (
          <div className="space-y-3">
            <p>{t("onb.welcomeBody")}</p>
            <ul className="list-disc space-y-2 pl-5 text-muted">
              {[...TERMS_POINTS, ...PRIVACY_POINTS].map((key) => (
                <li key={key}>{t(key)}</li>
              ))}
            </ul>
            <Checkbox
              label={t("onb.accept")}
              checked={accepted}
              onChange={(e) => setAccepted(e.target.checked)}
            />
            <Button disabled={!accepted} onClick={() => setStep(1)}>
              {t("common.next")}
            </Button>
          </div>
        ) : null}

        {step === 1 ? (
          <form onSubmit={saveName} className="space-y-4">
            <Input
              label={t("account.displayName")}
              maxLength={120}
              value={name}
              onChange={(e) => setName(e.target.value)}
            />
            <LanguageSelect />
            <p className="text-sm text-muted">{t("lang.hint")}</p>
            {error ? <ErrorState error={error} /> : null}
            <Button type="submit" busy={busy}>
              {t("common.next")}
            </Button>
          </form>
        ) : null}

        {step === 2 ? (
          profiles.length > 0 ? (
            <div className="space-y-3">
              <p>{profiles.map((p) => p.label).join(", ")}</p>
              <Button onClick={() => setStep(3)}>{t("common.next")}</Button>
            </div>
          ) : (
            <ProfileForm
              onSaved={(saved) => {
                selectProfile(saved.id);
                reloadProfiles();
                setStep(3);
              }}
            />
          )
        ) : null}

        {step === 3 ? (
          <div className="space-y-2">
            <Checkbox
              label={t("account.memoryConsent")}
              checked={memory}
              onChange={(e) => setMemory(e.target.checked)}
            />
            <Checkbox
              label={t("account.notificationConsent")}
              checked={notify}
              onChange={(e) => setNotify(e.target.checked)}
            />
            <Checkbox
              label={t("account.analyticsConsent")}
              checked={analytics}
              onChange={(e) => setAnalytics(e.target.checked)}
            />
            {error ? <ErrorState error={error} /> : null}
            <Button busy={busy} onClick={finish}>
              {t("common.finish")}
            </Button>
          </div>
        ) : null}
      </Card>
      {step > 0 ? (
        <Button variant="ghost" className="mt-2" onClick={() => setStep(step - 1)}>
          ← {t("common.back")}
        </Button>
      ) : null}
    </div>
  );
}
