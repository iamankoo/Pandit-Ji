"use client";

import { DashaTree } from "@/components/dasha-tree";
import { useI18n } from "@/components/i18n";
import { ProfileGate } from "@/components/profile-gate";
import { Alert, Card, ErrorState, Facts, Loading, PageHeader, Table } from "@/components/ui";
import { useResource } from "@/components/use-resource";
import type { BirthProfile, DashaResponse, Transitions } from "@/lib/api/types";
import { formatDate } from "@/lib/client/format";

function range(now: Date): string {
  const start = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
  const end = new Date(start);
  end.setUTCFullYear(end.getUTCFullYear() + 3);
  return `start_utc=${start.toISOString()}&end_utc=${end.toISOString()}&depth=2`;
}

function Dasha({ profile }: { profile: BirthProfile }) {
  const { t, term, locale } = useI18n();
  const dasha = useResource<DashaResponse>(`birth-profiles/${profile.id}/dasha?depth=3`);
  const changes = useResource<Transitions>(
    `birth-profiles/${profile.id}/dasha/transitions?${range(new Date())}`,
  );

  if (dasha.error) return <ErrorState error={dasha.error} onRetry={dasha.reload} />;
  if (!dasha.data) return <Loading />;
  if (dasha.data.status === "not_evaluable") {
    return <Alert tone="warn">{t("error.birthTimeRequired")}</Alert>;
  }
  const { current, facts } = dasha.data;

  return (
    <div className="space-y-4">
      <Card title={t("dasha.current")}>
        <Facts
          items={(["mahadasha", "antardasha", "pratyantar"] as const).map((level) => {
            const p = current[level];
            return [
              t(`dasha.${level}`),
              p
                ? `${term(p.lord)} · ${formatDate(locale, p.start_utc)} – ${formatDate(locale, p.end_utc)}`
                : "—",
            ];
          })}
        />
        <p className="mt-2 text-sm text-muted">{t("dasha.fact")}</p>
      </Card>

      <Card title={t("dasha.upcoming")}>
        {changes.error ? <ErrorState error={changes.error} onRetry={changes.reload} /> : null}
        {changes.loading ? <Loading /> : null}
        {changes.data ? (
          <Table
            caption={t("dasha.upcoming")}
            head={[
              t("common.from"),
              t("dasha.mahadasha") + " / " + t("dasha.antardasha"),
              t("common.to"),
            ]}
            rows={changes.data.transitions.map((p) => [
              formatDate(locale, p.start_utc),
              `${t(`dasha.${p.level}`)}: ${term(p.lord)}`,
              formatDate(locale, p.end_utc),
            ])}
          />
        ) : null}
      </Card>

      <Card title={t("dasha.all")}>
        <DashaTree
          periods={facts.periods}
          currentIds={Object.values(current).map((p) => p!.period_id)}
        />
      </Card>
    </div>
  );
}

export default function DashaPage() {
  const { t } = useI18n();
  return (
    <>
      <PageHeader title={t("dasha.title")} />
      <ProfileGate needsTime>{(profile) => <Dasha profile={profile} />}</ProfileGate>
    </>
  );
}
