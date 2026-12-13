"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useState, type FormEvent } from "react";

import { useApp } from "@/components/app-context";
import { useI18n } from "@/components/i18n";
import { Button, Card, ErrorState, Facts, Input, Loading } from "@/components/ui";
import { ProfileSelect } from "@/components/profile-gate";
import { useResource } from "@/components/use-resource";
import type { BirthProfile, PanchangResponse, TransitResponse } from "@/lib/api/types";
import { formatDate, formatTime, todayIn } from "@/lib/client/format";
import { DOMAINS } from "@/lib/domains";

function greetingKey(hour: number): string {
  if (hour < 12) return "dash.morning";
  return hour < 17 ? "dash.afternoon" : "dash.evening";
}

function Today({ profile }: { profile: BirthProfile }) {
  const { t, term, locale } = useI18n();
  const zone = Intl.DateTimeFormat().resolvedOptions().timeZone;
  const date = todayIn(zone);
  const panchang = useResource<PanchangResponse>("panchang", {
    method: "POST",
    body: {
      date,
      latitude: profile.latitude,
      longitude: profile.longitude,
      timezone: profile.timezone,
    },
  });
  const transit = useResource<TransitResponse>(
    profile.birth_time ? `birth-profiles/${profile.id}/transits` : null,
    { method: "POST", body: {} },
  );
  const day = panchang.data?.panchang;
  const states = transit.data?.facts.snapshot?.states;
  const moon = states?.find((s) => s.body === "moon");
  const slow = states?.filter((s) => ["jupiter", "saturn", "rahu", "ketu"].includes(s.body));
  const at = (name: "tithis" | "nakshatras") => day?.[name].find((e) => e.current_at_sunrise);

  return (
    <div className="grid gap-4 md:grid-cols-2">
      <Card title={t("dash.moon")}>
        {panchang.loading ? <Loading /> : null}
        {panchang.error ? <ErrorState error={panchang.error} onRetry={panchang.reload} /> : null}
        {day ? (
          <div className="space-y-1">
            {moon ? (
              <p className="text-lg font-semibold">{t("dash.moonIn", { sign: term(moon.sign) })}</p>
            ) : null}
            {moon?.house_from_moon ? (
              <p className="text-muted">{t("dash.fromNatal", { house: moon.house_from_moon })}</p>
            ) : null}
            <p>
              {t("panchang.nakshatra")}: {term(at("nakshatras")?.name)}
            </p>
            <p>
              {t("panchang.tithi")}: {term(at("tithis")?.name)}
            </p>
          </div>
        ) : null}
      </Card>

      <Card
        title={t("dash.transit")}
        action={
          <Link href="/app/transits" className="underline">
            {t("common.open")}
          </Link>
        }
      >
        {!profile.birth_time ? <p className="text-muted">{t("error.birthTimeRequired")}</p> : null}
        {transit.loading ? <Loading /> : null}
        {transit.error ? <ErrorState error={transit.error} onRetry={transit.reload} /> : null}
        {slow ? (
          <Facts
            items={slow.map((s) => [
              term(s.body),
              `${term(s.sign)}${s.house_from_moon ? ` · ${s.house_from_moon}` : ""}`,
            ])}
          />
        ) : null}
        {transit.data ? <p className="mt-2 text-sm text-muted">{t("transit.raw")}</p> : null}
      </Card>

      <Card
        title={t("dash.panchang")}
        className="md:col-span-2"
        action={
          <Link href="/app/panchang" className="underline">
            {t("common.open")}
          </Link>
        }
      >
        {day ? (
          <>
            <p className="mb-2 text-muted">
              {formatDate(locale, day.date)} ·{" "}
              {t("dash.placeNote", {
                place: profile.place_label ?? `${profile.latitude}, ${profile.longitude}`,
              })}
            </p>
            <Facts
              items={[
                [t("panchang.vara"), term(day.vara?.weekday)],
                [t("panchang.yoga"), term(day.yogas.find((y) => y.current_at_sunrise)?.name)],
                [
                  t("dash.sunrise"),
                  day.sunrise.instant
                    ? formatTime(locale, day.sunrise.instant.utc, day.timezone)
                    : "—",
                ],
                [
                  t("dash.sunset"),
                  day.sunset.instant
                    ? formatTime(locale, day.sunset.instant.utc, day.timezone)
                    : "—",
                ],
              ]}
            />
          </>
        ) : panchang.loading ? (
          <Loading />
        ) : null}
      </Card>
    </div>
  );
}

export default function DashboardPage() {
  const { user, profile, profiles } = useApp();
  const { t } = useI18n();
  const router = useRouter();
  const [question, setQuestion] = useState("");
  const [greeting, setGreeting] = useState("dash.morning");

  useEffect(() => {
    // eslint-disable-next-line react-hooks/set-state-in-effect -- the device clock, after mount
    setGreeting(greetingKey(new Date().getHours()));
  }, []);
  useEffect(() => {
    if (profiles.length === 0) router.replace("/app/onboarding");
  }, [profiles.length, router]);

  const ask = (event: FormEvent) => {
    event.preventDefault();
    // Handed over in memory for this tab, so the question never appears in a URL or a log.
    window.sessionStorage.setItem("pj_question", question.trim());
    router.push("/app/chat");
  };

  return (
    <div className="space-y-4">
      <header>
        <h1 className="text-2xl font-semibold sm:text-3xl">
          {t(greeting)}
          {user.display_name ? `, ${user.display_name}` : ""}
        </h1>
      </header>

      <Card title={t("chat.title")}>
        <form onSubmit={ask} className="flex flex-col gap-2 sm:flex-row sm:items-end">
          <div className="flex-1">
            <Input
              label={t("chat.message")}
              placeholder={t("dash.askPlaceholder")}
              maxLength={2000}
              value={question}
              onChange={(e) => setQuestion(e.target.value)}
            />
          </div>
          <Button type="submit" disabled={!question.trim()}>
            {t("dash.ask")}
          </Button>
        </form>
      </Card>

      <h2 className="text-xl font-semibold">{t("dash.today")}</h2>
      <ProfileSelect />
      {profile ? <Today key={profile.id} profile={profile} /> : null}

      <Card title={t("life.title")}>
        <ul className="grid grid-cols-2 gap-2 sm:grid-cols-4">
          {DOMAINS.map((d) => (
            <li key={d}>
              <Link
                href={`/app/life/${d}`}
                className="flex min-h-12 items-center justify-center rounded-control border border-line px-2 text-center font-medium hover:bg-surface-2"
              >
                {t(`domain.${d}`)}
              </Link>
            </li>
          ))}
        </ul>
      </Card>
    </div>
  );
}
