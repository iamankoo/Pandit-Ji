"use client";

import { useI18n } from "@/components/i18n";
import { Alert, Card, Facts, Table } from "@/components/ui";
import type { Instant, PanchangElement, PanchangResponse } from "@/lib/api/types";
import { formatDate, formatDateTime, formatTime } from "@/lib/client/format";

export function PanchangDay({ day }: { day: PanchangResponse["panchang"] }) {
  const { t, term, locale } = useI18n();
  const time = (value: Instant | null | undefined) =>
    value ? formatTime(locale, value.utc, day.timezone) : "—";
  const elements: [string, PanchangElement[]][] = [
    ["panchang.tithi", day.tithis],
    ["panchang.nakshatra", day.nakshatras],
    ["panchang.yoga", day.yogas],
    ["panchang.karana", day.karanas],
  ];

  return (
    <div className="space-y-4">
      {day.status !== "success" ? (
        <Alert tone="warn">{day.reason?.replaceAll("_", " ") ?? day.status}</Alert>
      ) : null}
      <Card title={formatDate(locale, day.date)}>
        <Facts
          items={[
            [t("panchang.vara"), term(day.vara?.weekday)],
            [
              t("panchang.paksha"),
              day.tithi_at_sunrise ? t(`panchang.${day.tithi_at_sunrise.paksha}`) : "—",
            ],
            [t("panchang.amanta"), term(day.lunar_month?.amanta_month, "month")],
            [t("panchang.purnimanta"), term(day.lunar_month?.purnimanta_month, "month")],
            [t("dash.sunrise"), time(day.sunrise.instant)],
            [t("dash.sunset"), time(day.sunset.instant)],
            [t("panchang.moonrise"), time(day.moonrise.instant)],
            [t("panchang.moonset"), time(day.moonset.instant)],
          ]}
        />
      </Card>
      <Card>
        <Table
          caption={t("panchang.title")}
          head={[t("common.details"), t("common.from"), t("common.to")]}
          rows={elements.flatMap(([key, list]) =>
            list.map((e) => [
              <span key="name">
                <span className="text-muted">{t(key)}: </span>
                <strong>{term(e.name)}</strong>
              </span>,
              formatDateTime(locale, e.start.utc, day.timezone),
              formatDateTime(locale, e.end.utc, day.timezone),
            ]),
          )}
        />
      </Card>
      {day.day_parts.length > 0 ? (
        <Card title={t("panchang.dayParts")}>
          <Table
            caption={t("panchang.dayParts")}
            head={[t("common.details"), t("common.from"), t("common.to")]}
            rows={day.day_parts.map((p) => [
              `${t(`panchang.${p.kind}`)} (${t(`panchang.${p.period}`)})`,
              time(p.start),
              time(p.end),
            ])}
          />
        </Card>
      ) : null}
      {day.not_implemented.length > 0 ? (
        <Card title={t("panchang.notIncluded")}>
          <ul className="list-disc pl-5 text-sm text-muted">
            {day.not_implemented.map((item) => (
              <li key={item.item}>
                {item.item}: {item.reason}
              </li>
            ))}
          </ul>
        </Card>
      ) : null}
      {day.warnings.map((warning) => (
        <p key={warning} className="text-sm text-muted">
          {warning}
        </p>
      ))}
    </div>
  );
}
