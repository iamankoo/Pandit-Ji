"use client";

import { useI18n } from "@/components/i18n";
import { Alert, Empty, PageHeader } from "@/components/ui";

/** The backend returns no remedies (none is source-verified), so none is shown. */
export default function RemediesPage() {
  const { t } = useI18n();
  return (
    <>
      <PageHeader title={t("remedies.title")} />
      <Empty title={t("common.notAvailable")}>
        <p className="max-w-lg">{t("remedies.body")}</p>
      </Empty>
      <div className="mt-4">
        <Alert>{t("remedies.policy")}</Alert>
      </div>
    </>
  );
}
