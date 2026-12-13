"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState, type FormEvent } from "react";

import { useApp } from "@/components/app-context";
import { useI18n } from "@/components/i18n";
import { ProfileGate } from "@/components/profile-gate";
import { Button, Card, Checkbox, Empty, ErrorState, Loading, PageHeader } from "@/components/ui";
import { useResource } from "@/components/use-resource";
import { api } from "@/lib/api/client";
import type { BirthProfile, Report } from "@/lib/api/types";
import { formatDate } from "@/lib/client/format";
import { ADULT_DOMAINS, DOMAINS } from "@/lib/domains";

const LANGUAGE = { en: "EN", hi: "HI", hg: "HG" } as const;

function NewReport({ profile }: { profile: BirthProfile }) {
  const { t, locale } = useI18n();
  const router = useRouter();
  const [chosen, setChosen] = useState<string[]>([]);
  const [adult, setAdult] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>(null);
  const needsAdult = chosen.some((d) => ADULT_DOMAINS.has(d));

  const create = async (event: FormEvent) => {
    event.preventDefault();
    setBusy(true);
    setError(null);
    try {
      const report = await api<Report>("reports", {
        method: "POST",
        body: {
          profile_id: profile.id,
          domains: chosen,
          language: LANGUAGE[locale],
          subject_adult_confirmed: adult ? true : null,
        },
      });
      router.push(`/app/reports/${report.id}`);
    } catch (cause) {
      setError(cause);
      setBusy(false);
    }
  };

  return (
    <Card title={t("report.new")}>
      <form onSubmit={create} className="space-y-3">
        <fieldset>
          <legend className="mb-1 font-medium">{t("report.areas")}</legend>
          <div className="grid gap-x-4 sm:grid-cols-2">
            {DOMAINS.map((d) => (
              <Checkbox
                key={d}
                label={t(`domain.${d}`)}
                checked={chosen.includes(d)}
                onChange={(e) =>
                  setChosen((all) => (e.target.checked ? [...all, d] : all.filter((x) => x !== d)))
                }
              />
            ))}
          </div>
        </fieldset>
        {needsAdult ? (
          <>
            <Checkbox
              label={t("chat.adult")}
              checked={adult}
              onChange={(e) => setAdult(e.target.checked)}
            />
            {!adult ? <p className="text-sm text-muted">{t("report.adultNeeded")}</p> : null}
          </>
        ) : null}
        {chosen.length === 0 ? (
          <p className="text-sm text-muted">{t("report.chooseArea")}</p>
        ) : null}
        {error ? <ErrorState error={error} /> : null}
        <Button type="submit" busy={busy} disabled={chosen.length === 0 || (needsAdult && !adult)}>
          {t("report.create")}
        </Button>
      </form>
    </Card>
  );
}

export default function ReportsPage() {
  const { profiles } = useApp();
  const { t, locale } = useI18n();
  const list = useResource<{ items: Report[] }>("reports");
  const label = (id: string) => profiles.find((p) => p.id === id)?.label ?? "—";

  return (
    <>
      <PageHeader title={t("report.title")} />
      <div className="space-y-4">
        <ProfileGate needsTime>{(profile) => <NewReport profile={profile} />}</ProfileGate>
        {list.error ? <ErrorState error={list.error} onRetry={list.reload} /> : null}
        {list.loading ? <Loading /> : null}
        {list.data && list.data.items.length === 0 ? <Empty title={t("report.none")} /> : null}
        <ul className="space-y-2">
          {list.data?.items.map((r) => (
            <li key={r.id}>
              <Link
                href={`/app/reports/${r.id}`}
                className="block rounded-card border border-line bg-surface p-4 hover:bg-surface-2"
              >
                <p className="font-medium">
                  {label(r.profile_id)} · {r.domains.map((d) => t(`domain.${d}`)).join(", ")}
                </p>
                <p className="text-sm text-muted">
                  {t(`report.${r.status}`)}
                  {r.created_at
                    ? ` · ${t("report.created", { date: formatDate(locale, r.created_at) })}`
                    : ""}
                </p>
              </Link>
            </li>
          ))}
        </ul>
      </div>
    </>
  );
}
