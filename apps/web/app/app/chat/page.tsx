"use client";

import { useEffect, useRef, useState, type FormEvent } from "react";

import { VerifiedClaims } from "@/components/claims";
import { useI18n } from "@/components/i18n";
import { ProfileGate } from "@/components/profile-gate";
import { Alert, Button, Card, Checkbox, ErrorState, PageHeader } from "@/components/ui";
import { api } from "@/lib/api/client";
import type { BirthProfile, ChatAnswer } from "@/lib/api/types";
import { detectLanguage } from "@/lib/i18n/detect";

interface Turn {
  id: number;
  question: string;
  answer?: ChatAnswer;
  error?: unknown;
}

function Answer({ answer }: { answer: ChatAnswer }) {
  const { t } = useI18n();
  if (answer.status === "refused") {
    return (
      <Alert tone="warn">
        <p className="font-medium">{t("chat.refused")}</p>
        {answer.language_user_message ? <p>{answer.language_user_message}</p> : null}
      </Alert>
    );
  }
  if (answer.status === "insufficient_evidence") {
    return (
      <Alert tone="warn">
        <p className="font-medium">{t("chat.insufficient")}</p>
        {answer.language_user_message ? <p>{answer.language_user_message}</p> : null}
      </Alert>
    );
  }
  return (
    <div className="space-y-3">
      <VerifiedClaims claims={answer.claims} />
      {answer.status === "degraded" ? <Alert tone="warn">{t("chat.partial")}</Alert> : null}
      {answer.disclaimers.length > 0 ? (
        <ul className="text-sm text-muted">
          {answer.disclaimers.map((code) => (
            <li key={code}>{t(`disclaimer.${code}`)}</li>
          ))}
        </ul>
      ) : null}
      <p className="text-sm text-muted">{t("chat.verifiedMeaning")}</p>
    </div>
  );
}

function Conversation({ profile }: { profile: BirthProfile }) {
  const { t } = useI18n();
  const [turns, setTurns] = useState<Turn[]>([]);
  const [message, setMessage] = useState("");
  const [adult, setAdult] = useState(false);
  const [busy, setBusy] = useState(false);
  const controller = useRef<AbortController | null>(null);
  const conversation = useRef<string | null>(null);
  const nextId = useRef(0);

  useEffect(() => {
    const carried = window.sessionStorage.getItem("pj_question");
    if (carried) {
      window.sessionStorage.removeItem("pj_question");
      // eslint-disable-next-line react-hooks/set-state-in-effect -- a question typed on Home
      setMessage(carried);
    }
    return () => controller.current?.abort();
  }, []);

  const send = async (question: string, id: number) => {
    controller.current = new AbortController();
    setBusy(true);
    const update = (patch: Partial<Turn>) =>
      setTurns((all) => all.map((turn) => (turn.id === id ? { id, question, ...patch } : turn)));
    update({});
    try {
      const answer = await api<ChatAnswer>("chat", {
        method: "POST",
        signal: controller.current.signal,
        body: {
          message: question,
          profile_id: profile.id,
          language: detectLanguage(question),
          conversation_id: conversation.current,
          subject_adult_confirmed: adult ? true : null,
        },
      });
      conversation.current = answer.conversation_id;
      update({ answer });
    } catch (error) {
      if (controller.current.signal.aborted)
        setTurns((all) => all.filter((turn) => turn.id !== id));
      else update({ error });
    } finally {
      setBusy(false);
    }
  };

  const submit = (event: FormEvent) => {
    event.preventDefault();
    const question = message.trim();
    if (!question || busy) return;
    const id = ++nextId.current;
    setTurns((all) => [...all, { id, question }]);
    setMessage("");
    void send(question, id);
  };

  return (
    <div className="space-y-4">
      <p className="text-sm text-muted">{t("chat.history")}</p>
      <ol aria-live="polite" className="space-y-4">
        {turns.map((turn) => (
          <li key={turn.id}>
            <Card>
              <p className="text-sm font-medium text-muted">{t("chat.you")}</p>
              <p className="mb-3 whitespace-pre-wrap">{turn.question}</p>
              <p className="text-sm font-medium text-muted">{t("app.name")}</p>
              {turn.answer ? <Answer answer={turn.answer} /> : null}
              {turn.error ? (
                <ErrorState error={turn.error} onRetry={() => void send(turn.question, turn.id)} />
              ) : null}
              {!turn.answer && !turn.error ? (
                <div className="space-y-2">
                  <p role="status">{t("chat.thinking")}</p>
                  <Button variant="secondary" onClick={() => controller.current?.abort()}>
                    {t("common.cancel")}
                  </Button>
                </div>
              ) : null}
            </Card>
          </li>
        ))}
      </ol>
      <form onSubmit={submit} className="space-y-2">
        <label htmlFor="question" className="block text-sm font-medium">
          {t("chat.message")}
        </label>
        <textarea
          id="question"
          rows={3}
          maxLength={2000}
          value={message}
          placeholder={t("dash.askPlaceholder")}
          onChange={(e) => setMessage(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === "Enter" && !e.shiftKey && !e.nativeEvent.isComposing) {
              e.preventDefault();
              e.currentTarget.form?.requestSubmit();
            }
          }}
          className="w-full rounded-control border border-line bg-surface p-3 text-base"
        />
        <Checkbox
          label={t("chat.adult")}
          checked={adult}
          onChange={(e) => setAdult(e.target.checked)}
        />
        <Button type="submit" busy={busy} disabled={!message.trim()}>
          {t("chat.send")}
        </Button>
        <p className="text-sm text-muted">{t("chat.voice")}</p>
      </form>
    </div>
  );
}

export default function ChatPage() {
  const { t } = useI18n();
  return (
    <>
      <PageHeader title={t("chat.title")} note={t("chat.intro")} />
      <ProfileGate needsTime>{(profile) => <Conversation profile={profile} />}</ProfileGate>
    </>
  );
}
