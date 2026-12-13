"use client";

import Link from "next/link";
import { useState, type FormEvent } from "react";

import { useApp } from "@/components/app-context";
import { useI18n } from "@/components/i18n";
import { LanguageSelect } from "@/components/language-select";
import { signOut } from "@/components/shell";
import { Alert, Button, Card, Checkbox, ErrorState, Input, PageHeader } from "@/components/ui";
import { api } from "@/lib/api/client";
import { downloadJson } from "@/lib/client/format";

export default function AccountPage() {
  const { user, reloadUser } = useApp();
  const { t } = useI18n();
  const [name, setName] = useState(user.display_name ?? "");
  const [error, setError] = useState<unknown>(null);
  const [saved, setSaved] = useState(false);
  const [confirm, setConfirm] = useState("");

  const run = async (action: () => Promise<unknown>) => {
    setError(null);
    setSaved(false);
    try {
      await action();
      reloadUser();
      setSaved(true);
    } catch (cause) {
      setError(cause);
    }
  };

  const consent = (
    field: "memory_consent" | "notification_consent" | "analytics_consent",
    value: boolean,
  ) => run(() => api("users/me/privacy", { method: "PUT", body: { [field]: value } }));

  const saveName = (event: FormEvent) => {
    event.preventDefault();
    void run(() =>
      api("users/me", { method: "PATCH", body: { display_name: name.trim() || null } }),
    );
  };

  const remove = async () => {
    setError(null);
    try {
      await api("users/me", { method: "DELETE" });
      await signOut();
    } catch (cause) {
      setError(cause);
    }
  };

  return (
    <>
      <PageHeader title={t("account.title")} />
      <div className="space-y-4">
        {error ? <ErrorState error={error} /> : null}
        {saved ? <Alert tone="ok">{t("common.saved")}</Alert> : null}
        <Card>
          <form onSubmit={saveName} className="space-y-3">
            <Input
              label={t("account.displayName")}
              maxLength={120}
              value={name}
              onChange={(e) => setName(e.target.value)}
            />
            <Button type="submit">{t("common.save")}</Button>
          </form>
          <div className="mt-4">
            <LanguageSelect />
            <p className="mt-1 text-sm text-muted">{t("lang.hint")}</p>
          </div>
        </Card>
        <Card title={t("account.consents")}>
          <Checkbox
            label={t("account.memoryConsent")}
            checked={user.memory_consent}
            onChange={(e) => void consent("memory_consent", e.target.checked)}
          />
          <p className="mb-2 text-sm text-muted">{t("account.memoryOffWarning")}</p>
          <Checkbox
            label={t("account.notificationConsent")}
            checked={user.notification_consent}
            onChange={(e) => void consent("notification_consent", e.target.checked)}
          />
          <Checkbox
            label={t("account.analyticsConsent")}
            checked={user.analytics_consent}
            onChange={(e) => void consent("analytics_consent", e.target.checked)}
          />
        </Card>
        <Card title={t("account.data")}>
          <div className="space-y-3">
            <Button
              variant="secondary"
              onClick={() =>
                void api<unknown>("users/me/export").then(
                  (data) => downloadJson("pandit-ji-my-data.json", data),
                  setError,
                )
              }
            >
              {t("account.export")}
            </Button>
            <p className="flex gap-4 text-sm">
              <Link href="/privacy" className="underline">
                {t("legal.privacy")}
              </Link>
              <Link href="/legal" className="underline">
                {t("legal.terms")}
              </Link>
            </p>
          </div>
        </Card>
        <Card title={t("account.delete")}>
          <p className="mb-3">{t("account.deleteBody")}</p>
          <div className="max-w-xs space-y-3">
            <Input
              label={t("account.deleteConfirm")}
              value={confirm}
              autoComplete="off"
              onChange={(e) => setConfirm(e.target.value)}
            />
            <Button variant="danger" disabled={confirm !== "DELETE"} onClick={remove}>
              {t("account.delete")}
            </Button>
          </div>
        </Card>
      </div>
    </>
  );
}
