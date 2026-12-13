"use client";

import Link from "next/link";
import { useState, type FormEvent } from "react";

import { useApp } from "@/components/app-context";
import { CompatibilityResult } from "@/components/compatibility-result";
import { useI18n } from "@/components/i18n";
import {
  Button,
  buttonClass,
  Card,
  Checkbox,
  Empty,
  ErrorState,
  PageHeader,
  Select,
} from "@/components/ui";
import { api } from "@/lib/api/client";
import type { CompatibilityResponse } from "@/lib/api/types";

const SYSTEMS = [
  ["ASHTAKOOT_MUHURTA_CHINTAMANI_VIVAHA_21_37_V1", "compat.ashtakoot"],
  ["TEN_PORUTHAM_KALAPRAKASIKA_IYER_1917_XIII_V1", "compat.porutham"],
] as const;

export default function CompatibilityPage() {
  const { profiles } = useApp();
  const { t } = useI18n();
  const usable = profiles.filter((p) => p.birth_time !== null);
  const [a, setA] = useState(usable[0]?.id ?? "");
  const [b, setB] = useState(usable[1]?.id ?? "");
  const [system, setSystem] = useState<string>(SYSTEMS[0][0]);
  const [consent, setConsent] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>(null);
  const [result, setResult] = useState<CompatibilityResponse["compatibility"] | null>(null);

  const compare = async (event: FormEvent) => {
    event.preventDefault();
    setBusy(true);
    setError(null);
    setResult(null);
    try {
      const response = await api<CompatibilityResponse>("compatibility", {
        method: "POST",
        body: {
          profile_a_id: a,
          profile_b_id: b,
          profile: system,
          participant_consent_attested: true,
        },
      });
      setResult(response.compatibility);
    } catch (cause) {
      setError(cause);
    } finally {
      setBusy(false);
    }
  };

  const options = usable.map((p) => (
    <option key={p.id} value={p.id}>
      {p.label}
    </option>
  ));

  return (
    <>
      <PageHeader title={t("compat.title")} />
      {usable.length < 2 ? (
        <Empty title={t("compat.needTwo")}>
          <Link href="/app/profiles" className={buttonClass()}>
            {t("profile.add")}
          </Link>
        </Empty>
      ) : (
        <div className="space-y-4">
          <Card>
            <form onSubmit={compare} className="space-y-3">
              <div className="grid gap-3 sm:grid-cols-3">
                <Select
                  label={t("compat.first")}
                  value={a}
                  onChange={(e) => (setA(e.target.value), setResult(null))}
                >
                  {options}
                </Select>
                <Select
                  label={t("compat.second")}
                  value={b}
                  onChange={(e) => (setB(e.target.value), setResult(null))}
                >
                  {options}
                </Select>
                <Select
                  label={t("compat.system")}
                  value={system}
                  onChange={(e) => (setSystem(e.target.value), setResult(null))}
                >
                  {SYSTEMS.map(([id, key]) => (
                    <option key={id} value={id}>
                      {t(key)}
                    </option>
                  ))}
                </Select>
              </div>
              <Checkbox
                label={t("compat.consent")}
                checked={consent}
                onChange={(e) => setConsent(e.target.checked)}
              />
              {error ? <ErrorState error={error} /> : null}
              <Button type="submit" busy={busy} disabled={!consent || !a || !b || a === b}>
                {t("compat.compare")}
              </Button>
            </form>
          </Card>
          {result ? <CompatibilityResult result={result} /> : null}
        </div>
      )}
    </>
  );
}
