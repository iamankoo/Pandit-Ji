"use client";

import { useEffect, useState } from "react";

import { api } from "@/lib/api/client";
import type { Report } from "@/lib/api/types";

const DELAY_MS = 2000;
const MAX_POLLS = 90; // about three minutes; after that the person can refresh

/** One report, checked again while the background job is still preparing it. */
export function useReport(id: string | null) {
  const [state, setState] = useState<{ id: string | null; report: Report | null; error: unknown }>({
    id: null,
    report: null,
    error: null,
  });
  const [version, setVersion] = useState(0);

  useEffect(() => {
    if (!id) return;
    const controller = new AbortController();
    let timer: ReturnType<typeof setTimeout>;
    let polls = 0;
    const load = () => {
      api<Report>(`reports/${id}`, { signal: controller.signal }).then(
        (report) => {
          setState({ id, report, error: null });
          if (report.status === "pending" && ++polls < MAX_POLLS)
            timer = setTimeout(load, DELAY_MS);
        },
        (error: unknown) => {
          if (!controller.signal.aborted) setState({ id, report: null, error });
        },
      );
    };
    load();
    return () => {
      controller.abort();
      clearTimeout(timer);
    };
  }, [id, version]);

  const current = state.id === id;
  return {
    report: current ? state.report : null,
    error: current ? state.error : null,
    reload: () => setVersion((v) => v + 1),
  };
}
