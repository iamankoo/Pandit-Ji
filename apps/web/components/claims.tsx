"use client";

import { useI18n } from "@/components/i18n";
import type { Claim } from "@/lib/api/types";

/**
 * Statements released by the verification layer. A claim is labelled verified only when the backend
 * says the verifier decided it; anything else is not rendered. Text is rendered as plain text.
 */
export function VerifiedClaims({ claims }: { claims: Claim[] }) {
  const { t } = useI18n();
  const verified = claims.filter((c) => c.verified_by);
  if (verified.length === 0) return <p className="text-muted">{t("chat.noClaims")}</p>;
  return (
    <ul className="space-y-3">
      {verified.map((claim) => (
        <li key={claim.claim_id} className="border-l-4 border-ok pl-3">
          <p className="whitespace-pre-wrap">{claim.text}</p>
          <p className="text-sm text-ok">✓ {t("chat.verified")}</p>
          {claim.references.length > 0 ? (
            <details className="text-sm text-muted">
              <summary className="cursor-pointer">
                {t("chat.evidence", { count: claim.references.length })}
              </summary>
              <ul className="mt-1 space-y-1 break-all">
                {claim.references.map((r) => (
                  <li key={`${r.bundle_ref}:${r.evidence_id}`}>
                    <code>{r.evidence_id}</code>
                  </li>
                ))}
              </ul>
            </details>
          ) : null}
        </li>
      ))}
    </ul>
  );
}
