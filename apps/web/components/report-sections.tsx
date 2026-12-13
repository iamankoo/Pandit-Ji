"use client";

import { VerifiedClaims } from "@/components/claims";
import { useI18n } from "@/components/i18n";
import { Alert, Card } from "@/components/ui";
import type { ReportSection } from "@/lib/api/types";
import { hasMessage } from "@/lib/i18n/core";

/** One domain's structured result, exactly as evaluated: status, reasons and verified claims. */
export function Section({ section }: { section: ReportSection }) {
  const { t } = useI18n();
  const reason = (code: string) =>
    hasMessage(`reason.${code}`) ? t(`reason.${code}`) : t("reason.OTHER", { code });
  return (
    <Card
      title={
        hasMessage(`domain.${section.domain}`) ? t(`domain.${section.domain}`) : section.domain
      }
    >
      <div className="space-y-3">
        <p className="font-medium">
          {t(`domainStatus.${section.status}`)} · {t(`support.${section.support}`)}
        </p>
        {section.reasons.length > 0 ? (
          <ul className="list-disc pl-5 text-muted">
            {section.reasons.map((code) => (
              <li key={code}>{reason(code)}</li>
            ))}
          </ul>
        ) : null}
        {section.status === "POLICY_BLOCKED" ? (
          <Alert tone="warn">{t("reason.POLICY_BLOCKED")}</Alert>
        ) : null}
        <p className="text-sm text-muted">
          {t("life.evidenceCount", { count: section.evidence_count })}
        </p>
        {section.narration.state === "verified" ? (
          <>
            <VerifiedClaims claims={section.narration.claims} />
            <p className="text-sm text-muted">{t("chat.verifiedMeaning")}</p>
          </>
        ) : (
          <p className="text-muted">
            {section.narration.reason === "LLM_UNAVAILABLE" ||
            section.narration.reason === "llm_unavailable"
              ? t("error.llmUnavailable")
              : t("life.noNarration")}
          </p>
        )}
      </div>
    </Card>
  );
}
