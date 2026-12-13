// The browser's only way to the backend: same-origin requests to the session proxy.

export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    message: string,
    readonly requestId: string | null = null,
  ) {
    super(message);
  }
}

export interface RequestOptions {
  method?: "GET" | "POST" | "PUT" | "PATCH" | "DELETE";
  body?: unknown;
  signal?: AbortSignal;
  headers?: Record<string, string>;
}

const BASE = "/api/backend/";

async function once<T>(path: string, options: RequestOptions): Promise<T> {
  let response: Response;
  try {
    response = await fetch(`${BASE}${path}`, {
      method: options.method ?? "GET",
      headers: {
        ...(options.body === undefined ? {} : { "Content-Type": "application/json" }),
        ...options.headers,
      },
      body: options.body === undefined ? undefined : JSON.stringify(options.body),
      signal: options.signal,
      cache: "no-store",
    });
  } catch (cause) {
    if (options.signal?.aborted) throw cause;
    throw new ApiError(0, "network", "network");
  }
  if (response.status === 204) return undefined as T;
  const body: unknown = await response.json().catch(() => null);
  if (!response.ok) {
    const error = (body as { error?: { code?: string; message?: string; request_id?: string } })
      ?.error;
    throw new ApiError(
      response.status,
      error?.code ?? "generic",
      error?.message ?? response.statusText,
      error?.request_id ?? null,
    );
  }
  return body as T;
}

/** Only reads are repeated, and only once, when the server could not be reached. */
export async function api<T>(path: string, options: RequestOptions = {}): Promise<T> {
  const read = (options.method ?? "GET") === "GET";
  try {
    return await once<T>(path, options);
  } catch (error) {
    if (read && error instanceof ApiError && [0, 502, 504].includes(error.status)) {
      return once<T>(path, options);
    }
    throw error;
  }
}

const CODE_KEYS: Record<string, string> = {
  network: "error.network",
  upstream_unreachable: "error.network",
  upstream_timeout: "error.timeout",
  rate_limited: "error.rateLimited",
  llm_unavailable: "error.llmUnavailable",
  generation_failed: "error.generationFailed",
  birth_time_required: "error.birthTimeRequired",
  ambiguous_local_time: "error.ambiguousTime",
  nonexistent_local_time: "error.nonexistentTime",
  invalid_timezone: "error.invalidTimezone",
  label_exists: "error.labelExists",
  profile_limit_reached: "error.profileLimit",
  version_conflict: "error.versionConflict",
  consent_required: "error.consentRequired",
  queue_unavailable: "error.queueUnavailable",
  not_found: "error.notFound",
  validation_error: "error.validation",
  unauthorized: "state.signedOut",
};

/** The translation key for an error; internal messages are never shown. */
export function errorKey(error: unknown): string {
  return (error instanceof ApiError && CODE_KEYS[error.code]) || "error.generic";
}
