"use client";

import Link from "next/link";
import { useParams, useRouter } from "next/navigation";
import { useState } from "react";

import { useI18n } from "@/components/i18n";
import { Section } from "@/components/report-sections";
import { Alert, Button, ErrorState, Loading, PageHeader } from "@/components/ui";
import { useReport } from "@/components/use-report";
import { api } from "@/lib/api/client";
import { downloadJson, formatDateTime } from "@/lib/client/format";

export default function ReportPage() {
  const { id } = useParams<{ id: string }>();
  const { t, locale } = useI18n();
  const router = useRouter();
  const { report, error, reload } = useReport(/^[0-9a-f-]{36}$/i.test(id) ? id : null);
  const [removeError, setRemoveError] = useState<unknown>(null);
  const [confirming, setConfirming] = useState(false);

  const remove = async () => {
    try {
      await api(`reports/${id}`, { method: "DELETE" });
      router.replace("/app/reports");
    } catch (cause) {
      setRemoveError(cause);
    }
  };

  return (
    <>
      <Link href="/app/reports" className="underline">
        ← {t("report.title")}
      </Link>
      <div className="mt-3">
        <PageHeader title={t("report.title")} />
      </div>
      {error ? <ErrorState error={error} onRetry={reload} /> : null}
      {!report && !error ? <Loading /> : null}
      {report ? (
        <div className="space-y-4">
          <Alert
            tone={report.status === "failed" ? "error" : report.status === "ready" ? "ok" : "info"}
          >
            {t("report.status")}: {t(`report.${report.status}`)}
          </Alert>
          {report.status === "pending" ? (
            <Button variant="secondary" onClick={reload}>
              {t("common.refresh")}
            </Button>
          ) : null}
          {report.content ? (
            <>
              <p className="text-sm text-muted">
                {t("report.created", { date: formatDateTime(locale, report.content.generated_at) })}
              </p>
              {report.content.sections.map((s) => (
                <Section key={s.domain} section={s} />
              ))}
              <p className="text-sm text-muted">
                {t("disclaimer.TRADITIONAL_INTERPRETIVE")} {t("disclaimer.NO_GUARANTEED_OUTCOME")}{" "}
                {t("disclaimer.NOT_PROFESSIONAL_ADVICE")}
              </p>
              <Button
                variant="secondary"
                onClick={() => downloadJson(`pandit-ji-report-${report.id}.json`, report)}
              >
                {t("report.download")}
              </Button>
            </>
          ) : null}
          {removeError ? <ErrorState error={removeError} /> : null}
          {confirming ? (
            <div className="flex flex-wrap items-center gap-2">
              <span>{t("common.confirmDelete")}</span>
              <Button variant="danger" onClick={remove}>
                {t("common.delete")}
              </Button>
              <Button variant="secondary" onClick={() => setConfirming(false)}>
                {t("common.cancel")}
              </Button>
            </div>
          ) : (
            <Button variant="danger" onClick={() => setConfirming(true)}>
              {t("common.delete")}
            </Button>
          )}
        </div>
      ) : null}
    </>
  );
}
