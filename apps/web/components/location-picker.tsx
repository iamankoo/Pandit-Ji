"use client";

import { useState } from "react";

import { useI18n } from "@/components/i18n";
import { Alert, Button, Input, Select } from "@/components/ui";
import { PLACES, type Place } from "@/lib/client/places";

export interface PlaceValue {
  latitude: string;
  longitude: string;
  timezone: string;
  name: string;
}

export function toPlaceValue(place: Place): PlaceValue {
  return {
    latitude: String(place.latitude),
    longitude: String(place.longitude),
    timezone: place.timezone,
    name: place.name,
  };
}

/** Coordinates and time zone, chosen from a city, the device, or typed. */
export function LocationFields({
  value,
  onChange,
  allowCurrent = true,
}: {
  value: PlaceValue;
  onChange: (value: PlaceValue) => void;
  allowCurrent?: boolean;
}) {
  const { t } = useI18n();
  const [denied, setDenied] = useState(false);
  const city = PLACES.find((p) => p.name === value.name && String(p.latitude) === value.latitude);

  const useCurrent = () => {
    setDenied(false);
    navigator.geolocation?.getCurrentPosition(
      (position) =>
        onChange({
          latitude: position.coords.latitude.toFixed(4),
          longitude: position.coords.longitude.toFixed(4),
          timezone: Intl.DateTimeFormat().resolvedOptions().timeZone,
          name: "",
        }),
      () => setDenied(true),
    );
  };

  return (
    <div className="space-y-3">
      <Select
        label={t("location.city")}
        value={city?.name ?? ""}
        onChange={(e) => {
          const place = PLACES.find((p) => p.name === e.target.value);
          onChange(place ? toPlaceValue(place) : { ...value, name: "" });
        }}
      >
        <option value="">{t("location.custom")}</option>
        {PLACES.map((p) => (
          <option key={p.name} value={p.name}>
            {p.name}
          </option>
        ))}
      </Select>
      <div className="grid gap-3 sm:grid-cols-3">
        <Input
          label={t("location.latitude")}
          inputMode="decimal"
          type="number"
          step="any"
          min={-90}
          max={90}
          required
          value={value.latitude}
          onChange={(e) => onChange({ ...value, latitude: e.target.value, name: "" })}
        />
        <Input
          label={t("location.longitude")}
          inputMode="decimal"
          type="number"
          step="any"
          min={-180}
          max={180}
          required
          value={value.longitude}
          onChange={(e) => onChange({ ...value, longitude: e.target.value, name: "" })}
        />
        <Input
          label={t("location.timezone")}
          required
          maxLength={64}
          value={value.timezone}
          onChange={(e) => onChange({ ...value, timezone: e.target.value })}
        />
      </div>
      {allowCurrent ? (
        <Button variant="ghost" onClick={useCurrent}>
          {t("location.useCurrent")}
        </Button>
      ) : null}
      {denied ? <Alert tone="warn">{t("location.denied")}</Alert> : null}
    </div>
  );
}
