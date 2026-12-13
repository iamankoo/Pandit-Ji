"use client";

import Link from "next/link";
import type { ReactNode } from "react";

import { useApp } from "@/components/app-context";
import { useI18n } from "@/components/i18n";
import { Alert, buttonClass, Empty, Select } from "@/components/ui";
import type { BirthProfile } from "@/lib/api/types";

export function ProfileSelect() {
  const { profiles, profile, selectProfile } = useApp();
  const { t } = useI18n();
  if (!profile) return null;
  return (
    <div className="mb-4 max-w-xs">
      <Select
        label={t("profile.choose")}
        value={profile.id}
        onChange={(e) => selectProfile(e.target.value)}
      >
        {profiles.map((p) => (
          <option key={p.id} value={p.id}>
            {p.label}
          </option>
        ))}
      </Select>
    </div>
  );
}

/** Shows the screen for the selected profile, or says exactly why it cannot be shown. */
export function ProfileGate({
  needsTime = false,
  children,
}: {
  needsTime?: boolean;
  children: (profile: BirthProfile) => ReactNode;
}) {
  const { profile } = useApp();
  const { t } = useI18n();
  if (!profile) {
    return (
      <Empty title={t("profile.none")}>
        <Link href="/app/profiles" className={buttonClass()}>
          {t("profile.add")}
        </Link>
      </Empty>
    );
  }
  return (
    <>
      <ProfileSelect />
      {needsTime && profile.birth_time === null ? (
        <Alert tone="warn">
          <p>{t("error.birthTimeRequired")}</p>
          <p className="text-sm text-muted">{t("profile.timeNote")}</p>
        </Alert>
      ) : (
        <div key={`${profile.id}:${profile.version}`}>{children(profile)}</div>
      )}
    </>
  );
}
