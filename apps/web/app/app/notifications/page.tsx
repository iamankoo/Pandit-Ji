"use client";

import { useI18n } from "@/components/i18n";
import { Alert, Card, Empty, ErrorState, Loading, PageHeader } from "@/components/ui";
import { useResource } from "@/components/use-resource";
import type { ScheduledNotification } from "@/lib/api/types";
import { formatDateTime } from "@/lib/client/format";

export default function NotificationsPage() {
  const { t, locale } = useI18n();
  const list = useResource<{ items: ScheduledNotification[] }>("notifications");
  return (
    <>
      <PageHeader title={t("notif.title")} />
      <div className="space-y-4">
        <Alert>{t("notif.body")}</Alert>
        {list.error ? <ErrorState error={list.error} onRetry={list.reload} /> : null}
        {list.loading ? <Loading /> : null}
        {list.data && list.data.items.length === 0 ? <Empty title={t("notif.none")} /> : null}
        {list.data?.items.map((n) => (
          <Card key={n.id} title={n.topic}>
            <p>{n.message}</p>
            <p className="text-sm text-muted">{formatDateTime(locale, n.scheduled_for)}</p>
          </Card>
        ))}
      </div>
    </>
  );
}
