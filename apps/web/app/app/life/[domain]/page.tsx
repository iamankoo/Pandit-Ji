"use client";

import { useParams } from "next/navigation";
import { useState } from "react";

import { useI18n } from "@/components/i18n";
import { ProfileGate } from "@/components/profile-gate";
import { Section } from "@/components/report-sections";
import { Alert, Button, Checkbox, ErrorState, Loading, PageHeader } from "@/components/ui";
import { useReport } from "@/components/use-report";
import { useResource } from "@/components/use-resource";
import { api } from "@/lib/api/client";
import type { BirthProfile, Report } from "@/lib/api/types";
import { formatDate } from "@/lib/client/format";
import { ADULT_DOMAINS, DOMAINS } from "@/lib/domains";
import { SERVER_LOCALE } from "@/lib/i18n/core";

function Domain({ profile, domain }: { profile: BirthProfile; domain: string }) {
  const { t, locale } = useI18n();
  const list = useResource<{ items: Report[] }>("reports");
  const [created, setCreated] = useState<string | null>(null);
  const [adult, setAdult] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>(null);
  const latest =
    created ??
    list.data?.items.find((r) => r.profile_id === profile.id && r.domains.includes(domain))?.id ??
    null;
  const report = useReport(latest);
  const section = report.report?.content?.sections.find((s) => s.domain === domain);
  const needsAdult = ADULT_DOMAINS.has(domain);

  const generate = async () => {
    setBusy(true);
    setError(null);
    try {
      const next = await api<Report>("reports", {
        method: "POST",
        body: {
          profile_id: profile.id,
          domains: [domain],
          language:
            SERVER_LOCALE[locale] === "en" ? "EN" : SERVER_LOCALE[locale] === "hi" ? "HI" : "HG",
          subject_adult_confirmed: adult ? true : null,
        },
      });
      setCreated(next.id);
    } catch (cause) {
      setError(cause);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="space-y-4">
      {needsAdult ? (
        <Checkbox
          label={t("chat.adult")}
          checked={adult}
          onChange={(e) => setAdult(e.target.checked)}
        />
      ) : null}
      <Button busy={busy} disabled={needsAdult && !adult} onClick={generate}>
        {t("life.generate")}
      </Button>
      {error ? <ErrorState error={error} /> : null}
      {list.error ? <ErrorState error={list.error} onRetry={list.reload} /> : null}
      {report.error ? <ErrorState error={report.error} onRetry={report.reload} /> : null}
      {!list.loading && !latest ? <p className="text-muted">{t("life.none")}</p> : null}
      {list.loading || (latest && !report.report && !report.error) ? <Loading /> : null}
      {report.report?.status === "pending" ? <Alert>{t("report.pending")}</Alert> : null}
      {report.report?.status === "failed" ? <Alert tone="error">{t("report.failed")}</Alert> : null}
      {section ? (
        <>
          <p className="text-sm text-muted">
            {t("life.latest", { date: formatDate(locale, report.report!.content!.generated_at) })}
          </p>
          <Section section={section} />
        </>
      ) : null}
    </div>
  );
}

export default function DomainPage() {
  const { domain } = useParams<{ domain: string }>();
  const { t } = useI18n();
  if (!DOMAINS.includes(domain)) return <Alert tone="error">{t("error.notFound")}</Alert>;
  return (
    <>
      <PageHeader title={t(`domain.${domain}`)} note={t("life.body")} />
      <ProfileGate needsTime>
        {(profile) => <Domain key={domain} profile={profile} domain={domain} />}
      </ProfileGate>
    </>
  );
}
