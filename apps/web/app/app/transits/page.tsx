"use client";

import { useState } from "react";

import { useI18n } from "@/components/i18n";
import { ProfileGate } from "@/components/profile-gate";
import { Alert, Card, ErrorState, Input, Loading, PageHeader, Table } from "@/components/ui";
import { useResource } from "@/components/use-resource";
import type { BirthProfile, TransitResponse } from "@/lib/api/types";
import { formatDateTime, formatDegree } from "@/lib/client/format";

function Transits({ profile }: { profile: BirthProfile }) {
  const { t, term, locale } = useI18n();
  const [date, setDate] = useState("");
  const resource = useResource<TransitResponse>(`birth-profiles/${profile.id}/transits`, {
    method: "POST",
    body: { include_sade_sati: true, ...(date ? { at_utc: `${date}T06:30:00Z` } : {}) },
  });
  const snapshot = resource.data?.facts.snapshot;

  return (
    <div className="space-y-4">
      <Alert>{t("transit.raw")}</Alert>
      <div className="max-w-xs">
        <Input
          label={t("common.date")}
          type="date"
          value={date}
          onChange={(e) => setDate(e.target.value)}
        />
      </div>
      {resource.error ? <ErrorState error={resource.error} onRetry={resource.reload} /> : null}
      {resource.loading ? <Loading /> : null}
      {snapshot ? (
        <>
          <Card title={`${t("transit.at")} ${formatDateTime(locale, snapshot.at_utc)}`}>
            <Table
              caption={t("transit.title")}
              head={[
                "kundli.planet",
                "kundli.sign",
                "kundli.degree",
                "kundli.nakshatra",
                "kundli.pada",
                "transit.fromMoon",
                "kundli.status",
              ].map((k) => t(k))}
              rows={snapshot.states.map((s) => [
                term(s.body),
                term(s.sign),
                formatDegree(s.degree_in_sign),
                term(s.nakshatra),
                s.pada,
                s.house_from_moon ?? "—",
                s.retrograde ? t("kundli.retrograde") : "—",
              ])}
            />
          </Card>
          {snapshot.sade_sati ? (
            <Card title={t("transit.sadeSati")}>
              <p>
                {snapshot.sade_sati.in_band
                  ? t("transit.sadeSatiIn", { phase: snapshot.sade_sati.phase ?? "—" })
                  : t("transit.sadeSatiOut")}
              </p>
            </Card>
          ) : null}
          <Card title={t("transit.contacts")}>
            <Table
              caption={t("transit.contacts")}
              head={[t("transit.title"), t("common.details"), t("kundli.title"), t("kundli.sign")]}
              rows={snapshot.contacts.map((c) => [
                term(c.transit_body),
                t(c.kind === "conjunction" ? "transit.conjunction" : "transit.aspect"),
                term(c.natal_body),
                term(c.transit_sign),
              ])}
            />
          </Card>
        </>
      ) : null}
    </div>
  );
}

export default function TransitsPage() {
  const { t } = useI18n();
  return (
    <>
      <PageHeader title={t("transit.title")} />
      <ProfileGate needsTime>{(profile) => <Transits profile={profile} />}</ProfileGate>
    </>
  );
}
