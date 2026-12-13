"use client";

import { DashaTree } from "@/components/dasha-tree";
import { useI18n } from "@/components/i18n";
import { ProfileGate } from "@/components/profile-gate";
import { Alert, Card, ErrorState, Loading, PageHeader } from "@/components/ui";
import { useResource } from "@/components/use-resource";
import type { BirthProfile, DashaResponse } from "@/lib/api/types";

function Timeline({ profile }: { profile: BirthProfile }) {
  const { t, term } = useI18n();
  const dasha = useResource<DashaResponse>(`birth-profiles/${profile.id}/dasha?depth=2`);
  if (dasha.error) return <ErrorState error={dasha.error} onRetry={dasha.reload} />;
  if (!dasha.data) return <Loading />;
  if (dasha.data.status === "not_evaluable") {
    return <Alert tone="warn">{t("error.birthTimeRequired")}</Alert>;
  }
  const { facts, current } = dasha.data;
  const major = facts.periods.filter((p) => p.level === "mahadasha");
  const first = Date.parse(major[0]?.start_utc ?? "");
  const total = Date.parse(major.at(-1)?.end_utc ?? "") - first;
  const now = Date.parse(dasha.data.at_utc);

  return (
    <div className="space-y-4">
      <Card>
        <div className="relative" aria-hidden="true">
          <div className="flex h-10 overflow-hidden rounded-control border border-line">
            {major.map((p, i) => (
              <div
                key={p.period_id}
                style={{
                  width: `${((Date.parse(p.end_utc) - Date.parse(p.start_utc)) / total) * 100}%`,
                }}
                className={`flex items-center justify-center overflow-hidden text-xs ${i % 2 ? "bg-surface" : "bg-surface-2"}`}
              >
                {term(p.lord)}
              </div>
            ))}
          </div>
          {now > first && now < first + total ? (
            <div
              className="absolute inset-y-0 w-0.5 bg-accent"
              style={{ left: `${((now - first) / total) * 100}%` }}
            />
          ) : null}
        </div>
        <p className="mt-2 text-sm text-muted">{t("dasha.fact")}</p>
      </Card>
      <Card>
        <DashaTree
          periods={facts.periods}
          currentIds={Object.values(current).map((p) => p!.period_id)}
        />
      </Card>
    </div>
  );
}

export default function TimelinePage() {
  const { t } = useI18n();
  return (
    <>
      <PageHeader title={t("timeline.title")} note={t("timeline.body")} />
      <ProfileGate needsTime>{(profile) => <Timeline profile={profile} />}</ProfileGate>
    </>
  );
}
