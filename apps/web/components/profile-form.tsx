"use client";

import { useState, type FormEvent } from "react";

import { useI18n } from "@/components/i18n";
import { LocationFields, type PlaceValue } from "@/components/location-picker";
import { Button, Checkbox, ErrorState, Input, Select } from "@/components/ui";
import { api } from "@/lib/api/client";
import type { BirthProfile, BirthProfileInput, TimePrecision } from "@/lib/api/types";
import { todayIn } from "@/lib/client/format";

export interface FormState {
  label: string;
  date: string;
  time: string;
  timeUnknown: boolean;
  precision: Exclude<TimePrecision, "unknown">;
  uncertaintyMinutes: string;
  place: PlaceValue;
  disambiguation: BirthProfileInput["disambiguation"];
}

export function initialState(profile?: BirthProfile): FormState {
  return {
    label: profile?.label ?? "",
    date: profile?.birth_date ?? "",
    time: profile?.birth_time?.slice(0, 5) ?? "",
    timeUnknown: profile ? profile.birth_time === null : false,
    precision: profile && profile.time_precision !== "unknown" ? profile.time_precision : "minute",
    uncertaintyMinutes: profile?.time_uncertainty_seconds
      ? String(profile.time_uncertainty_seconds / 60)
      : "",
    place: {
      latitude: profile ? String(profile.latitude) : "",
      longitude: profile ? String(profile.longitude) : "",
      timezone: profile?.timezone ?? "Asia/Kolkata",
      name: profile?.place_label ?? "",
    },
    disambiguation: profile?.disambiguation ?? "strict",
  };
}

/** The request body. A missing birth time stays missing; nothing is filled in. */
export function toInput(state: FormState): BirthProfileInput {
  const time = state.timeUnknown || !state.time ? null : `${state.time}:00`.slice(0, 8);
  const approximate = time !== null && state.precision === "approximate";
  const minutes = Number(state.uncertaintyMinutes);
  return {
    label: state.label.trim(),
    birth_date: state.date,
    birth_time: time,
    time_precision: time === null ? "unknown" : state.precision,
    time_uncertainty_seconds: approximate && minutes > 0 ? minutes * 60 : null,
    timezone: state.place.timezone.trim(),
    latitude: Number(state.place.latitude),
    longitude: Number(state.place.longitude),
    altitude_m: 0,
    place_label: state.place.name || null,
    disambiguation: state.disambiguation,
  };
}

export function ProfileForm({
  profile,
  onSaved,
  onCancel,
}: {
  profile?: BirthProfile;
  onSaved: (saved: BirthProfile) => void;
  onCancel?: () => void;
}) {
  const { t } = useI18n();
  const [state, setState] = useState(() => initialState(profile));
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>(null);
  // One key per form, so a repeated submission cannot create the profile twice.
  const [idempotencyKey] = useState(() => crypto.randomUUID());
  const set = (patch: Partial<FormState>) => setState((s) => ({ ...s, ...patch }));

  const submit = async (event: FormEvent) => {
    event.preventDefault();
    setBusy(true);
    setError(null);
    const body = toInput(state);
    try {
      const saved = profile
        ? await api<BirthProfile>(`birth-profiles/${profile.id}`, {
            method: "PUT",
            body: { ...body, expected_version: profile.version },
          })
        : await api<BirthProfile>("birth-profiles", {
            method: "POST",
            body,
            headers: {
              "Idempotency-Key": `${idempotencyKey}:${body.label}:${body.birth_date}`.slice(0, 128),
            },
          });
      onSaved(saved);
    } catch (cause) {
      setError(cause);
    } finally {
      setBusy(false);
    }
  };

  return (
    <form onSubmit={submit} className="space-y-4">
      <Input
        label={t("profile.label")}
        hint={t("profile.labelHint")}
        required
        maxLength={80}
        value={state.label}
        onChange={(e) => set({ label: e.target.value })}
      />
      <Input
        label={t("profile.date")}
        type="date"
        required
        min="1800-01-01"
        max={todayIn(Intl.DateTimeFormat().resolvedOptions().timeZone)}
        value={state.date}
        onChange={(e) => set({ date: e.target.value })}
      />
      <fieldset className="space-y-3">
        <legend className="sr-only">{t("profile.time")}</legend>
        <Checkbox
          label={t("profile.timeUnknown")}
          checked={state.timeUnknown}
          onChange={(e) => set({ timeUnknown: e.target.checked })}
        />
        {state.timeUnknown ? (
          <p className="text-sm text-muted">{t("profile.timeNote")}</p>
        ) : (
          <div className="grid gap-3 sm:grid-cols-2">
            <Input
              label={t("profile.time")}
              type="time"
              required
              value={state.time}
              onChange={(e) => set({ time: e.target.value })}
            />
            <Select
              label={t("profile.precision")}
              value={state.precision}
              onChange={(e) => set({ precision: e.target.value as FormState["precision"] })}
            >
              <option value="exact">{t("profile.exact")}</option>
              <option value="minute">{t("profile.minute")}</option>
              <option value="approximate">{t("profile.approximate")}</option>
            </Select>
            {state.precision === "approximate" ? (
              <Input
                label={t("profile.uncertainty")}
                type="number"
                min={1}
                max={1440}
                value={state.uncertaintyMinutes}
                onChange={(e) => set({ uncertaintyMinutes: e.target.value })}
              />
            ) : null}
          </div>
        )}
      </fieldset>
      <fieldset>
        <legend className="mb-2 font-medium">{t("profile.place")}</legend>
        <LocationFields
          value={state.place}
          onChange={(place) => set({ place })}
          allowCurrent={false}
        />
      </fieldset>
      {!state.timeUnknown ? (
        <Select
          label={t("profile.disambiguation")}
          value={state.disambiguation}
          onChange={(e) => set({ disambiguation: e.target.value as FormState["disambiguation"] })}
        >
          <option value="strict">{t("profile.strict")}</option>
          <option value="earlier">{t("profile.earlier")}</option>
          <option value="later">{t("profile.later")}</option>
        </Select>
      ) : null}
      {error ? <ErrorState error={error} /> : null}
      <div className="flex flex-wrap gap-2">
        <Button type="submit" busy={busy}>
          {t("common.save")}
        </Button>
        {onCancel ? (
          <Button variant="secondary" onClick={onCancel}>
            {t("common.cancel")}
          </Button>
        ) : null}
      </div>
    </form>
  );
}
