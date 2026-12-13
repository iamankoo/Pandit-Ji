"use client";

import { useI18n } from "@/components/i18n";
import type { Chart } from "@/lib/api/types";
import type { Locale } from "@/lib/i18n/core";

const SIGNS = [
  "aries",
  "taurus",
  "gemini",
  "cancer",
  "leo",
  "virgo",
  "libra",
  "scorpio",
  "sagittarius",
  "capricorn",
  "aquarius",
  "pisces",
];

const SHORT: Record<Locale, Record<string, string>> = {
  en: {
    sun: "Su",
    moon: "Mo",
    mars: "Ma",
    mercury: "Me",
    jupiter: "Ju",
    venus: "Ve",
    saturn: "Sa",
    rahu: "Ra",
    ketu: "Ke",
  },
  hi: {
    sun: "सू",
    moon: "चं",
    mars: "मं",
    mercury: "बु",
    jupiter: "गु",
    venus: "शु",
    saturn: "श",
    rahu: "रा",
    ketu: "के",
  },
  hg: {
    sun: "Su",
    moon: "Ch",
    mars: "Ma",
    mercury: "Bu",
    jupiter: "Gu",
    venus: "Sk",
    saturn: "Sh",
    rahu: "Ra",
    ketu: "Ke",
  },
};

// Centre of each house in the North Indian layout (house 1 at the top, counting anticlockwise).
const CENTRES: [number, number][] = [
  [200, 100],
  [100, 48],
  [48, 100],
  [100, 200],
  [48, 300],
  [100, 352],
  [200, 300],
  [300, 352],
  [352, 300],
  [300, 200],
  [352, 100],
  [300, 48],
];

/** Draws exactly the houses, signs and planet placements the engine returned. */
export function KundliChart({ chart, label }: { chart: Chart; label: string }) {
  const { locale, term, t } = useI18n();
  const houses = [...chart.houses].sort((a, b) => a.house - b.house);
  const description = houses
    .map((h) => {
      const inside = chart.planets.filter((p) => p.house === h.house).map((p) => term(p.body));
      return `${t("kundli.house")} ${h.house}: ${term(h.rashi)}${inside.length ? `, ${inside.join(", ")}` : ""}`;
    })
    .join(". ");

  return (
    <figure className="mx-auto w-full max-w-md">
      <svg
        viewBox="0 0 400 400"
        role="img"
        aria-label={`${label}. ${description}`}
        className="h-auto w-full"
      >
        <g fill="none" stroke="var(--line)" strokeWidth="2">
          <rect x="1" y="1" width="398" height="398" />
          <path d="M1 1 399 399M399 1 1 399M200 1 399 200 200 399 1 200Z" />
        </g>
        {houses.map((h) => {
          const [x, y] = CENTRES[h.house - 1] ?? [200, 200];
          const inside = chart.planets.filter((p) => p.house === h.house);
          const rows: string[] = [];
          for (let i = 0; i < inside.length; i += 3) {
            rows.push(
              inside
                .slice(i, i + 3)
                .map((p) => SHORT[locale][p.body] ?? p.body)
                .join(" "),
            );
          }
          const top = y - rows.length * 8;
          return (
            <g key={h.house} textAnchor="middle" aria-hidden="true">
              <text x={x} y={top} fontSize="14" fill="var(--accent)">
                {SIGNS.indexOf(h.rashi) + 1}
              </text>
              {rows.map((row, i) => (
                <text
                  key={row}
                  x={x}
                  y={top + 18 + i * 17}
                  fontSize="16"
                  fontWeight="600"
                  fill="var(--ink)"
                >
                  {row}
                </text>
              ))}
            </g>
          );
        })}
      </svg>
      <figcaption className="mt-2 text-center text-sm text-muted">
        {label} · {t("kundli.north")}
      </figcaption>
    </figure>
  );
}
