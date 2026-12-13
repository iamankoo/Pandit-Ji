"use client";

import { useState } from "react";

import { useI18n } from "@/components/i18n";
import type { DashaPeriod } from "@/lib/api/types";
import { formatDate } from "@/lib/client/format";

/** Periods nested by parent; children are built only when opened (there are hundreds). */
export function DashaTree({
  periods,
  currentIds,
}: {
  periods: DashaPeriod[];
  currentIds: string[];
}) {
  return <Level periods={periods} parent={null} currentIds={currentIds} />;
}

function Level({
  periods,
  parent,
  currentIds,
}: {
  periods: DashaPeriod[];
  parent: string | null;
  currentIds: string[];
}) {
  return (
    <ul className={parent ? "ml-4 border-l border-line pl-2" : ""}>
      {periods
        .filter((p) => p.parent_id === parent)
        .map((p) => (
          <Period key={p.period_id} period={p} periods={periods} currentIds={currentIds} />
        ))}
    </ul>
  );
}

function Period({
  period,
  periods,
  currentIds,
}: {
  period: DashaPeriod;
  periods: DashaPeriod[];
  currentIds: string[];
}) {
  const { t, term, locale } = useI18n();
  const [open, setOpen] = useState(false);
  const current = currentIds.includes(period.period_id);
  const hasChildren = periods.some((p) => p.parent_id === period.period_id);
  const text = (
    <>
      <span className="font-medium">
        {term(period.lord)} <span className="text-sm text-muted">{t(`dasha.${period.level}`)}</span>
        {current ? (
          <span className="ml-2 rounded-full bg-primary px-2 py-0.5 text-xs text-primary-ink">
            {t("timeline.now")}
          </span>
        ) : null}
      </span>
      <span className="text-sm text-muted">
        {formatDate(locale, period.start_utc)} – {formatDate(locale, period.end_utc)}
        {period.truncated_at_birth ? ` · ${t("dasha.atBirth")}` : ""}
      </span>
    </>
  );
  const row =
    "flex min-h-11 w-full flex-wrap items-center justify-between gap-x-4 rounded-control px-2 py-1 text-left";
  return (
    <li>
      {hasChildren ? (
        <button
          type="button"
          aria-expanded={open}
          onClick={() => setOpen(!open)}
          className={`${row} hover:bg-surface-2`}
        >
          {text}
        </button>
      ) : (
        <div className={row}>{text}</div>
      )}
      {open ? <Level periods={periods} parent={period.period_id} currentIds={currentIds} /> : null}
    </li>
  );
}
