"use client";

import Link from "next/link";

import { useI18n } from "@/components/i18n";
import { PageHeader } from "@/components/ui";
import { DOMAINS } from "@/lib/domains";

export default function LifePage() {
  const { t } = useI18n();
  return (
    <>
      <PageHeader title={t("life.title")} note={t("life.body")} />
      <ul className="grid grid-cols-2 gap-3 sm:grid-cols-3">
        {DOMAINS.map((d) => (
          <li key={d}>
            <Link
              href={`/app/life/${d}`}
              className="flex min-h-20 items-center justify-center rounded-card border border-line bg-surface text-center text-lg font-semibold shadow-card hover:bg-surface-2"
            >
              {t(`domain.${d}`)}
            </Link>
          </li>
        ))}
      </ul>
    </>
  );
}
