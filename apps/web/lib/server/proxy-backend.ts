// Forwards the browser's same-origin requests to the Phase 18 backend with the session's access
// token. It holds no business logic: paths, bodies and responses pass through unchanged.

import { NextResponse, type NextRequest } from "next/server";

import { serverConfig } from "./config";
import { sameOrigin } from "./guard";
import { refresh } from "./oidc";
import { clearSession, readSession, writeSession, type Session } from "./session";

const ALLOWED = new Set([
  "users",
  "birth-profiles",
  "chat",
  "reports",
  "jobs",
  "memory",
  "notifications",
  "panchang",
  "muhurta",
  "numerology",
  "compatibility",
]);
const MAX_BODY_BYTES = 262_144;
const SEGMENT = /^[A-Za-z0-9_.-]+$/;

function error(status: number, code: string, message: string): NextResponse {
  return NextResponse.json({ error: { code, message } }, { status });
}

export async function forward(request: NextRequest, path: string[]): Promise<NextResponse> {
  const [first] = path;
  if (!first || !ALLOWED.has(first) || path.some((s) => !SEGMENT.test(s) || /^\.+$/.test(s))) {
    return error(404, "not_found", "Unknown API path.");
  }
  const method = request.method;
  if (method !== "GET" && !sameOrigin(request)) {
    return error(403, "forbidden", "Cross-site request refused.");
  }

  let session = await readSession(request);
  if (!session) return error(401, "unauthorized", "Sign in to continue.");
  let renewed: Session | null = null;
  if (session.expiresAt - Date.now() < 30_000) {
    renewed = await refresh(session.refreshToken).catch(() => null);
    if (renewed) session = renewed;
  }

  const body = method === "GET" || method === "DELETE" ? undefined : await request.text();
  if (body && Buffer.byteLength(body) > MAX_BODY_BYTES) {
    return error(413, "payload_too_large", "The request body is too large.");
  }

  const { apiBaseUrl } = serverConfig();
  const url = `${apiBaseUrl}/api/v1/${path.join("/")}${request.nextUrl.search}`;
  // Generating a verified answer can take much longer than any other call.
  const timeout = first === "chat" ? 180_000 : 45_000;
  const send = (token: string) => {
    const headers = new Headers({ Authorization: `Bearer ${token}` });
    for (const name of ["content-type", "idempotency-key", "x-request-id"]) {
      const value = request.headers.get(name);
      if (value) headers.set(name, value);
    }
    return fetch(url, {
      method,
      headers,
      body,
      cache: "no-store",
      redirect: "manual",
      signal: AbortSignal.any([request.signal, AbortSignal.timeout(timeout)]),
    });
  };

  let upstream: Response;
  try {
    upstream = await send(session.accessToken);
    if (upstream.status === 401 && !renewed) {
      renewed = await refresh(session.refreshToken);
      if (renewed) upstream = await send(renewed.accessToken);
    }
  } catch (cause) {
    const timedOut = cause instanceof Error && cause.name === "TimeoutError";
    return timedOut
      ? error(504, "upstream_timeout", "The server took too long to answer.")
      : error(502, "upstream_unreachable", "The server could not be reached.");
  }

  const headers = new Headers({ "Cache-Control": "no-store" });
  for (const name of ["content-type", "x-request-id", "retry-after", "idempotent-replayed"]) {
    const value = upstream.headers.get(name);
    if (value) headers.set(name, value);
  }
  const empty = upstream.status === 204 || upstream.status === 304;
  const response = new NextResponse(empty ? null : await upstream.arrayBuffer(), {
    status: upstream.status,
    headers,
  });
  if (upstream.status === 401) clearSession(response);
  else if (renewed) await writeSession(response, renewed);
  return response;
}
