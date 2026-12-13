"use client";

import { useState, type FormEvent } from "react";

import { useApp } from "@/components/app-context";
import { useI18n } from "@/components/i18n";
import { LocationFields, toPlaceValue } from "@/components/location-picker";
import {
  Alert,
  Button,
  Card,
  Empty,
  ErrorState,
  Input,
  PageHeader,
  Select,
  Table,
} from "@/components/ui";
import { api } from "@/lib/api/client";
import type { MuhurtaResponse } from "@/lib/api/types";
import { formatDateTime, todayIn } from "@/lib/client/format";
import { PLACES } from "@/lib/client/places";

const PURPOSES = ["vivaha", "griha_pravesha", "chaula"] as const;

/** The engine's codes are S1 to S15, K1 to K14 and K30 (the new moon, the 15th of Krishna). */
function tithiLabel(t: (key: string) => string, code: string): string {
  const number = Number(code.slice(1));
  if (!Number.isInteger(number) || number === 0) return code;
  const paksha = t(code.startsWith("S") ? "panchang.shukla" : "panchang.krishna");
  return `${paksha} ${number === 30 ? 15 : number}`;
}

export default function MuhurtaPage() {
  const { profile } = useApp();
  const { t, term, locale } = useI18n();
  const [purpose, setPurpose] = useState<(typeof PURPOSES)[number]>("vivaha");
  const [place, setPlace] = useState(() =>
    profile
      ? {
          latitude: String(profile.latitude),
          longitude: String(profile.longitude),
          timezone: profile.timezone,
          name: profile.place_label ?? "",
        }
      : toPlaceValue(PLACES.find((p) => p.name === "Delhi")!),
  );
  const [start, setStart] = useState(() => todayIn(place.timezone));
  const [days, setDays] = useState("14");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>(null);
  const [result, setResult] = useState<MuhurtaResponse["muhurta"] | null>(null);

  const search = async (event: FormEvent) => {
    event.preventDefault();
    setBusy(true);
    setError(null);
    setResult(null);
    try {
      const response = await api<MuhurtaResponse>("muhurta/search", {
        method: "POST",
        body: {
          purpose,
          start_date: start,
          days: Number(days),
          latitude: Number(place.latitude),
          longitude: Number(place.longitude),
          timezone: place.timezone,
        },
      });
      setResult(response.muhurta);
    } catch (cause) {
      setError(cause);
    } finally {
      setBusy(false);
    }
  };

  return (
    <>
      <PageHeader title={t("muhurta.title")} note={t("muhurta.note")} />
      <div className="space-y-4">
        <Card>
          <form onSubmit={search} className="space-y-3">
            <div className="grid gap-3 sm:grid-cols-3">
              <Select
                label={t("muhurta.purpose")}
                value={purpose}
                onChange={(e) => setPurpose(e.target.value as (typeof PURPOSES)[number])}
              >
                {PURPOSES.map((p) => (
                  <option key={p} value={p}>
                    {t(`muhurta.${p}`)}
                  </option>
                ))}
              </Select>
              <Input
                label={t("muhurta.start")}
                type="date"
                required
                value={start}
                onChange={(e) => setStart(e.target.value)}
              />
              <Input
                label={t("muhurta.days")}
                type="number"
                min={1}
                max={31}
                required
                value={days}
                onChange={(e) => setDays(e.target.value)}
              />
            </div>
            <LocationFields value={place} onChange={setPlace} />
            <Button type="submit" busy={busy}>
              {t("muhurta.search")}
            </Button>
          </form>
        </Card>
        {error ? <ErrorState error={error} /> : null}
        {result ? (
          <>
            <Alert>{t("muhurta.note")}</Alert>
            {result.windows.length === 0 ? (
              <Empty title={t("muhurta.none")} />
            ) : (
              <Card title={t("muhurta.windows")}>
                <Table
                  caption={t("muhurta.windows")}
                  head={[
                    "common.from",
                    "common.to",
                    "panchang.tithi",
                    "panchang.nakshatra",
                    "kundli.lagna",
                    "muhurta.favourable",
                    "muhurta.middling",
                    "muhurta.notEvaluated",
                  ].map((k) => t(k))}
                  rows={result.windows.map((w) => [
                    formatDateTime(locale, w.start.utc, result.timezone),
                    formatDateTime(locale, w.end.utc, result.timezone),
                    tithiLabel(t, w.facts_at_midpoint.tithi),
                    term(w.facts_at_midpoint.nakshatra),
                    term(w.facts_at_midpoint.lagna_sign),
                    w.summary.favourable,
                    w.summary.middling,
                    w.summary.not_evaluable,
                  ])}
                />
              </Card>
            )}
          </>
        ) : null}
      </div>
    </>
  );
}
