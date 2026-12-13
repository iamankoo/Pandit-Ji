"use client";

import { useCallback, useEffect, useState } from "react";

import { api, ApiError, type RequestOptions } from "@/lib/api/client";

export interface Resource<T> {
  data: T | null;
  error: unknown;
  loading: boolean;
  reload: () => void;
}

/**
 * Load from the backend whenever the path or body changes; `null` means "not yet". The request is
 * cancelled when it is no longer needed, and a late answer to an old request is ignored.
 */
export function useResource<T>(
  path: string | null,
  options?: Pick<RequestOptions, "method" | "body">,
): Resource<T> {
  const key = path === null ? null : JSON.stringify([path, options?.method, options?.body]);
  const [version, setVersion] = useState(0);
  const [state, setState] = useState<{ key: string | null; data: T | null; error: unknown }>({
    key: null,
    data: null,
    error: null,
  });
  const reload = useCallback(() => {
    setState({ key: null, data: null, error: null });
    setVersion((v) => v + 1);
  }, []);

  useEffect(() => {
    if (key === null) return;
    const [target, method, body] = JSON.parse(key) as [string, RequestOptions["method"], unknown];
    const controller = new AbortController();
    api<T>(target, {
      method: method ?? "GET",
      body: body ?? undefined,
      signal: controller.signal,
    }).then(
      (data) => setState({ key, data, error: null }),
      (error: unknown) => {
        if (controller.signal.aborted) return;
        if (error instanceof ApiError && error.status === 401) {
          // eslint-disable-next-line @next/next/no-location-assign-relative-destination -- a full navigation: sign-in and sign-out leave the app
          window.location.assign(
            `/api/auth/login?returnTo=${encodeURIComponent(window.location.pathname)}`,
          );
          return;
        }
        setState({ key, data: null, error });
      },
    );
    return () => controller.abort();
  }, [key, version]);

  const current = state.key === key && key !== null;
  return {
    data: current ? state.data : null,
    error: current ? state.error : null,
    loading: key !== null && !current,
    reload,
  };
}
