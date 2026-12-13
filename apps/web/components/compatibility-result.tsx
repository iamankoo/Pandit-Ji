"use client";

import { useI18n } from "@/components/i18n";
import { Alert, Card, Table } from "@/components/ui";
import type { CompatibilityResponse } from "@/lib/api/types";

export function CompatibilityResult({
  result,
}: {
  result: CompatibilityResponse["compatibility"];
}) {
  const { t } = useI18n();
  const total = result.ashtakoot_total;
  return (
    <div className="space-y-4">
      <Alert>{t("compat.noVerdict")}</Alert>
      {result.reason ? <Alert tone="warn">{result.reason.replaceAll("_", " ")}</Alert> : null}
      {total ? (
        <Card title={t("compat.total")}>
          {total.points === null ? (
            <p>{t("compat.totalUnavailable", { factors: total.missing_factors.join(", ") })}</p>
          ) : (
            <p className="text-2xl font-semibold">
              {total.points} / {total.max_points}
            </p>
          )}
        </Card>
      ) : null}
      <Card title={t("compat.factors")}>
        <Table
          caption={t("compat.factors")}
          head={[t("compat.factors"), t("compat.points"), t("report.status"), t("common.details")]}
          rows={result.factors.map((f) => [
            f.name,
            f.points === null
              ? "—"
              : `${f.points}${f.max_points === null ? "" : ` / ${f.max_points}`}`,
            f.status === "evaluated"
              ? (f.classification?.replaceAll("_", " ") ?? "✓")
              : t("muhurta.notEvaluated"),
            <span key="note" className="block max-w-md whitespace-normal">
              {f.reason ? `${f.reason.replaceAll("_", " ")}. ` : ""}
              {f.note}
            </span>,
          ])}
        />
      </Card>
      {result.doshas.length > 0 ? (
        <Card title={t("compat.doshas")}>
          <ul className="space-y-1">
            {result.doshas.map((d) => (
              <li key={d.dosha_id} className="flex justify-between gap-4">
                <span>{d.name}</span>
                <span className="font-medium">
                  {d.state === "present"
                    ? t("compat.present")
                    : d.state === "absent"
                      ? t("compat.absent")
                      : d.state.replaceAll("_", " ")}
                </span>
              </li>
            ))}
          </ul>
        </Card>
      ) : null}
    </div>
  );
}
