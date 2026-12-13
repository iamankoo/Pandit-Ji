"use client";

import Link from "next/link";

import { useI18n } from "@/components/i18n";
import { Alert, Card, PageHeader } from "@/components/ui";

export function PolicyPage({ title, points }: { title: string; points: string[] }) {
  const { t } = useI18n();
  return (
    <main className="mx-auto max-w-3xl px-4 py-6 sm:px-6">
      <Link href="/" className="underline">
        ← {t("app.name")}
      </Link>
      <div className="mt-4">
        <PageHeader title={t(title)} />
      </div>
      <Card>
        <ul className="list-disc space-y-3 pl-5">
          {points.map((key) => (
            <li key={key}>{t(key)}</li>
          ))}
        </ul>
      </Card>
      <div className="mt-4">
        <Alert tone="warn">{t("legal.draft")}</Alert>
      </div>
    </main>
  );
}
