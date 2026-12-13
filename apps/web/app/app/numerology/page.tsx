"use client";

import { useState, type FormEvent } from "react";

import { useI18n } from "@/components/i18n";
import { ProfileGate } from "@/components/profile-gate";
import { Alert, Button, Card, ErrorState, Facts, Input, PageHeader, Select } from "@/components/ui";
import { api } from "@/lib/api/client";
import type { BirthProfile, NumerologyItem, NumerologyResponse } from "@/lib/api/types";

const SYSTEMS = {
  chaldean: { profile: "NUMEROLOGY_CHALDEAN_CHEIRO_1926_V1" },
  pythagorean: {
    profile: "NUMEROLOGY_PYTHAGOREAN_BALLIETT_1908_V1",
    master_number_policy: "retain_11_22",
  },
} as const;

function Numbers({ profile }: { profile: BirthProfile }) {
  const { t } = useI18n();
  const [name, setName] = useState("");
  const [system, setSystem] = useState<keyof typeof SYSTEMS>("chaldean");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>(null);
  const [result, setResult] = useState<NumerologyResponse["numerology"] | null>(null);

  const calculate = async (event: FormEvent) => {
    event.preventDefault();
    setBusy(true);
    setError(null);
    try {
      const response = await api<NumerologyResponse>("numerology", {
        method: "POST",
        body: {
          ...SYSTEMS[system],
          date_of_birth: profile.birth_date,
          latin_name: name.trim() || null,
        },
      });
      setResult(response.numerology);
    } catch (cause) {
      setError(cause);
    } finally {
      setBusy(false);
    }
  };

  const value = (item: NumerologyItem | null | undefined) =>
    item?.reduction ? String(item.reduction.value) : (item?.reason?.replaceAll("_", " ") ?? "—");

  return (
    <div className="space-y-4">
      <Card>
        <form onSubmit={calculate} className="space-y-3">
          <Input
            label={t("num.name")}
            maxLength={200}
            value={name}
            onChange={(e) => setName(e.target.value)}
          />
          <div className="max-w-xs">
            <Select
              label={t("num.system")}
              value={system}
              onChange={(e) => (setSystem(e.target.value as keyof typeof SYSTEMS), setResult(null))}
            >
              <option value="chaldean">{t("num.chaldean")}</option>
              <option value="pythagorean">{t("num.pythagorean")}</option>
            </Select>
          </div>
          {error ? <ErrorState error={error} /> : null}
          <Button type="submit" busy={busy}>
            {t("num.calculate")}
          </Button>
        </form>
      </Card>
      {result ? (
        <Card>
          <Facts
            items={[
              [t("num.moolank"), value(result.moolank)],
              [t("num.bhagyank"), value(result.bhagyank)],
              ...(result.name_number?.reduction
                ? ([[t("num.nameNumber"), String(result.name_number.reduction.value)]] as [
                    string,
                    string,
                  ][])
                : []),
            ]}
          />
        </Card>
      ) : null}
      <Alert>{t("num.note")}</Alert>
    </div>
  );
}

export default function NumerologyPage() {
  const { t } = useI18n();
  return (
    <>
      <PageHeader title={t("num.title")} />
      <ProfileGate>{(profile) => <Numbers profile={profile} />}</ProfileGate>
    </>
  );
}
