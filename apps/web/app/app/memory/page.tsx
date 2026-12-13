"use client";

import Link from "next/link";
import { useState, type FormEvent } from "react";

import { useApp } from "@/components/app-context";
import { useI18n } from "@/components/i18n";
import {
  Alert,
  Button,
  Card,
  Empty,
  ErrorState,
  Input,
  Loading,
  PageHeader,
} from "@/components/ui";
import { useResource } from "@/components/use-resource";
import { api } from "@/lib/api/client";
import type { MemoryItem } from "@/lib/api/types";

function Items() {
  const { t } = useI18n();
  const list = useResource<{ items: MemoryItem[] }>("memory");
  const [key, setKey] = useState("");
  const [note, setNote] = useState("");
  const [error, setError] = useState<unknown>(null);

  const run = async (action: () => Promise<unknown>) => {
    setError(null);
    try {
      await action();
      list.reload();
    } catch (cause) {
      setError(cause);
    }
  };

  const add = (event: FormEvent) => {
    event.preventDefault();
    void run(async () => {
      await api(`memory/${encodeURIComponent(key)}`, {
        method: "PUT",
        body: { value: { text: note }, kind: "note" },
      });
      setKey("");
      setNote("");
    });
  };

  return (
    <div className="space-y-4">
      <Card title={t("common.add")}>
        <form onSubmit={add} className="space-y-3">
          <Input
            label={t("memory.key")}
            hint={t("memory.keyHint")}
            required
            maxLength={80}
            pattern="[A-Za-z0-9_.\-]+"
            value={key}
            onChange={(e) => setKey(e.target.value)}
          />
          <Input
            label={t("memory.value")}
            required
            maxLength={500}
            value={note}
            onChange={(e) => setNote(e.target.value)}
          />
          <Button type="submit">{t("common.save")}</Button>
        </form>
      </Card>
      {error ? <ErrorState error={error} /> : null}
      {list.error ? <ErrorState error={list.error} onRetry={list.reload} /> : null}
      {list.loading ? <Loading /> : null}
      {list.data && list.data.items.length === 0 ? <Empty title={t("memory.none")} /> : null}
      {list.data?.items.map((item) => (
        <Card key={`${item.kind}:${item.key}`} title={item.key}>
          <p className="whitespace-pre-wrap break-words">
            {item.value.text ?? JSON.stringify(item.value)}
          </p>
          <Button
            variant="danger"
            className="mt-3"
            onClick={() =>
              void run(() => api(`memory/${encodeURIComponent(item.key)}`, { method: "DELETE" }))
            }
          >
            {t("common.delete")}
          </Button>
        </Card>
      ))}
      {list.data && list.data.items.length > 0 ? (
        <Button
          variant="danger"
          onClick={() => void run(() => api("memory", { method: "DELETE" }))}
        >
          {t("memory.clear")}
        </Button>
      ) : null}
    </div>
  );
}

export default function MemoryPage() {
  const { user } = useApp();
  const { t } = useI18n();
  return (
    <>
      <PageHeader title={t("memory.title")} note={t("memory.body")} />
      {user.memory_consent ? (
        <Items />
      ) : (
        <Alert>
          {t("memory.off")}{" "}
          <Link href="/app/account" className="underline">
            {t("account.title")}
          </Link>
        </Alert>
      )}
    </>
  );
}
