"use client";

import { useState } from "react";

import { useI18n } from "@/components/i18n";
import { KundliChart } from "@/components/kundli-chart";
import { ProfileGate } from "@/components/profile-gate";
import {
  Alert,
  Card,
  ErrorState,
  Facts,
  Loading,
  PageHeader,
  Select,
  Table,
} from "@/components/ui";
import { useResource } from "@/components/use-resource";
import type { BirthProfile, KundliResponse } from "@/lib/api/types";
import { formatDate, formatDegree } from "@/lib/client/format";

function Kundli({ profile }: { profile: BirthProfile }) {
  const { t, term, locale } = useI18n();
  const resource = useResource<KundliResponse>(`birth-profiles/${profile.id}/kundli`);
  const [varga, setVarga] = useState("1");

  if (resource.error) return <ErrorState error={resource.error} onRetry={resource.reload} />;
  if (!resource.data) return <Loading />;
  const { kundli } = resource.data;
  const chart =
    varga === "chandra" ? kundli.chandra_chart : (kundli.charts[varga] ?? kundli.charts["1"]!);
  const meta = kundli.astronomical.metadata;
  const nearBoundary = kundli.planets.some((p) => p.nakshatra.near_boundary);

  return (
    <div className="space-y-4">
      {profile.time_precision === "approximate" ? (
        <Alert tone="warn">{t("kundli.nearBoundary")}</Alert>
      ) : null}
      <Card title={t("kundli.chart")}>
        <div className="mb-3 max-w-xs">
          <Select
            label={t("kundli.chart")}
            value={varga}
            onChange={(e) => setVarga(e.target.value)}
          >
            {Object.values(kundli.charts)
              .sort((a, b) => a.varga - b.varga)
              .map((c) => (
                <option key={c.varga} value={c.varga}>
                  {c.varga === 1 ? term("d1") : c.varga === 9 ? term("d9") : c.label}
                </option>
              ))}
            <option value="chandra">{t("kundli.chandra")}</option>
          </Select>
        </div>
        <KundliChart
          chart={chart}
          label={varga === "chandra" ? t("kundli.chandra") : chart.label}
        />
      </Card>

      <Card title={t("kundli.planets")}>
        <p className="mb-2">
          {t("kundli.lagna")}: <strong>{term(kundli.lagna.rashi)}</strong>{" "}
          {formatDegree(kundli.lagna.degree_in_sign)}
        </p>
        <Table
          caption={t("kundli.planets")}
          head={[
            "kundli.planet",
            "kundli.sign",
            "kundli.degree",
            "kundli.nakshatra",
            "kundli.pada",
            "kundli.house",
            "kundli.status",
          ].map((k) => t(k))}
          rows={kundli.planets.map((p) => [
            term(p.body),
            term(p.rashi),
            formatDegree(p.degree_in_sign),
            `${term(p.nakshatra.nakshatra)}${p.nakshatra.near_boundary ? " *" : ""}`,
            p.nakshatra.pada,
            p.house,
            [
              p.dignity && p.dignity !== "neutral" ? t(`dignity.${p.dignity}`) : null,
              p.retrograde ? t("kundli.retrograde") : null,
              p.combust ? t("kundli.combust") : null,
            ]
              .filter(Boolean)
              .join(", ") || "—",
          ])}
        />
        {nearBoundary ? (
          <p className="mt-2 text-sm text-muted">* {t("kundli.nearBoundary")}</p>
        ) : null}
      </Card>

      <Card title={t("kundli.houses")}>
        <Table
          caption={t("kundli.houses")}
          head={[t("kundli.house"), t("kundli.sign"), t("kundli.lord")]}
          rows={kundli.houses.map((h) => [h.house, term(h.rashi), term(h.lord)])}
        />
      </Card>

      <Card title={t("kundli.birth")}>
        <Facts
          items={[
            [t("profile.date"), formatDate(locale, profile.birth_date)],
            [t("profile.time"), profile.birth_time?.slice(0, 5) ?? t("profile.unknown")],
            [t("location.timezone"), profile.timezone],
            [
              t("profile.place"),
              profile.place_label ?? `${profile.latitude}, ${profile.longitude}`,
            ],
          ]}
        />
      </Card>

      <Card title={t("kundli.method")}>
        <Facts
          items={[
            [t("kundli.ayanamsa"), term(meta.calculation_config.ayanamsa)],
            [t("kundli.nodes"), term(meta.calculation_config.node_convention)],
            [t("kundli.houseSystem"), term(kundli.metadata.house_system)],
            [t("kundli.precision"), t(`profile.${resource.data.time_precision}`)],
            [
              t("kundli.ephemeris"),
              meta.ephemeris_mode === "moshier" ? t("kundli.moshier") : meta.ephemeris_mode,
            ],
            ["Engine", `${kundli.metadata.engine_version} / ${kundli.metadata.standards_version}`],
          ]}
        />
      </Card>
    </div>
  );
}

export default function KundliPage() {
  const { t } = useI18n();
  return (
    <>
      <PageHeader title={t("kundli.title")} />
      <ProfileGate needsTime>{(profile) => <Kundli profile={profile} />}</ProfileGate>
    </>
  );
}
