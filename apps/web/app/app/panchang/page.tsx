"use client";

import { useState, type FormEvent } from "react";

import { useApp } from "@/components/app-context";
import { useI18n } from "@/components/i18n";
import { LocationFields, toPlaceValue } from "@/components/location-picker";
import { PanchangDay } from "@/components/panchang-day";
import { Button, Card, ErrorState, Input, Loading, PageHeader } from "@/components/ui";
import { useResource } from "@/components/use-resource";
import type { PanchangResponse } from "@/lib/api/types";
import { todayIn } from "@/lib/client/format";
import { PLACES } from "@/lib/client/places";

export default function PanchangPage() {
  const { profile } = useApp();
  const { t } = useI18n();
  const delhi = toPlaceValue(PLACES.find((p) => p.name === "Delhi")!);
  const [place, setPlace] = useState(() =>
    profile
      ? {
          latitude: String(profile.latitude),
          longitude: String(profile.longitude),
          timezone: profile.timezone,
          name: profile.place_label ?? "",
        }
      : delhi,
  );
  const [date, setDate] = useState(() => todayIn(place.timezone));
  const [query, setQuery] = useState(() => ({ date, place }));
  const resource = useResource<PanchangResponse>("panchang", {
    method: "POST",
    body: {
      date: query.date,
      latitude: Number(query.place.latitude),
      longitude: Number(query.place.longitude),
      timezone: query.place.timezone,
    },
  });

  const submit = (event: FormEvent) => {
    event.preventDefault();
    setQuery({ date, place });
  };

  return (
    <>
      <PageHeader title={t("panchang.title")} />
      <div className="space-y-4">
        <Card>
          <form onSubmit={submit} className="space-y-3">
            <Input
              label={t("common.date")}
              type="date"
              required
              value={date}
              onChange={(e) => setDate(e.target.value)}
            />
            <LocationFields value={place} onChange={setPlace} />
            <Button type="submit">{t("common.show")}</Button>
          </form>
        </Card>
        {resource.error ? <ErrorState error={resource.error} onRetry={resource.reload} /> : null}
        {resource.loading ? <Loading /> : null}
        {resource.data ? <PanchangDay day={resource.data.panchang} /> : null}
      </div>
    </>
  );
}
