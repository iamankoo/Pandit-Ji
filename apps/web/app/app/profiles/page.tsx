"use client";

import { useState } from "react";

import { useApp } from "@/components/app-context";
import { useI18n } from "@/components/i18n";
import { ProfileForm } from "@/components/profile-form";
import { Button, Card, Dialog, Empty, ErrorState, PageHeader } from "@/components/ui";
import { api } from "@/lib/api/client";
import type { BirthProfile } from "@/lib/api/types";
import { formatDate } from "@/lib/client/format";

export default function ProfilesPage() {
  const { profiles, reloadProfiles, selectProfile } = useApp();
  const { t, locale } = useI18n();
  const [editing, setEditing] = useState<BirthProfile | "new" | null>(null);
  const [removing, setRemoving] = useState<BirthProfile | null>(null);
  const [error, setError] = useState<unknown>(null);
  const [removed, setRemoved] = useState<string[]>([]);

  const remove = async () => {
    if (!removing) return;
    try {
      await api(`birth-profiles/${removing.id}`, { method: "DELETE" });
      setRemoved((ids) => [...ids, removing.id]);
      setRemoving(null);
      reloadProfiles();
    } catch (cause) {
      setError(cause);
    }
  };

  return (
    <>
      <PageHeader title={t("profile.title")} />
      {editing ? (
        <Card title={editing === "new" ? t("profile.add") : t("profile.edit")}>
          <ProfileForm
            profile={editing === "new" ? undefined : editing}
            onCancel={() => setEditing(null)}
            onSaved={(saved) => {
              selectProfile(saved.id);
              reloadProfiles();
              setEditing(null);
            }}
          />
        </Card>
      ) : (
        <div className="space-y-3">
          <Button onClick={() => setEditing("new")}>{t("profile.add")}</Button>
          {profiles.length === 0 ? <Empty title={t("profile.none")} /> : null}
          {profiles
            .filter((p) => !removed.includes(p.id))
            .map((p) => (
              <Card key={p.id} title={p.label}>
                <p>
                  {formatDate(locale, p.birth_date)} ·{" "}
                  {p.birth_time ? p.birth_time.slice(0, 5) : t("profile.unknown")} ·{" "}
                  {p.place_label ?? `${p.latitude}, ${p.longitude}`}
                </p>
                <p className="text-sm text-muted">
                  {p.timezone} · {t(`profile.${p.time_precision}`)}
                </p>
                <div className="mt-3 flex gap-2">
                  <Button variant="secondary" onClick={() => setEditing(p)}>
                    {t("common.edit")}
                  </Button>
                  <Button variant="danger" onClick={() => (setError(null), setRemoving(p))}>
                    {t("common.delete")}
                  </Button>
                </div>
              </Card>
            ))}
        </div>
      )}
      <Dialog
        open={removing !== null}
        title={t("common.confirmDelete")}
        onClose={() => setRemoving(null)}
      >
        <p className="mb-3">{removing?.label}</p>
        {error ? <ErrorState error={error} /> : null}
        <div className="flex gap-2">
          <Button variant="danger" onClick={remove}>
            {t("common.delete")}
          </Button>
          <Button variant="secondary" onClick={() => setRemoving(null)}>
            {t("common.cancel")}
          </Button>
        </div>
      </Dialog>
    </>
  );
}
