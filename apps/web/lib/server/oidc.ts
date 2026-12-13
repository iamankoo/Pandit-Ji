// OpenID Connect Authorization Code flow with PKCE against the self-hosted identity provider.

import { serverConfig } from "./config";
import type { Session } from "./session";

const TIMEOUT_MS = 10_000;

function endpoint(name: "auth" | "token" | "logout" | "registrations"): string {
  return `${serverConfig().issuer}/protocol/openid-connect/${name}`;
}

export function randomToken(bytes = 32): string {
  return Buffer.from(crypto.getRandomValues(new Uint8Array(bytes))).toString("base64url");
}

export async function challengeOf(verifier: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(verifier));
  return Buffer.from(digest).toString("base64url");
}

export function redirectUri(): string {
  return `${serverConfig().appUrl}/api/auth/callback`;
}

export async function authorizationUrl(options: {
  state: string;
  verifier: string;
  register?: boolean;
  locale?: string;
}): Promise<string> {
  const url = new URL(endpoint(options.register ? "registrations" : "auth"));
  url.search = new URLSearchParams({
    client_id: serverConfig().clientId,
    response_type: "code",
    scope: "openid",
    redirect_uri: redirectUri(),
    state: options.state,
    code_challenge: await challengeOf(options.verifier),
    code_challenge_method: "S256",
    ...(options.locale ? { ui_locales: options.locale } : {}),
  }).toString();
  return url.toString();
}

async function post(url: string, form: Record<string, string>): Promise<Response> {
  return fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams(form),
    signal: AbortSignal.timeout(TIMEOUT_MS),
    cache: "no-store",
  });
}

async function tokens(form: Record<string, string>): Promise<Session | null> {
  const response = await post(endpoint("token"), {
    client_id: serverConfig().clientId,
    ...form,
  });
  if (!response.ok) return null;
  const body = (await response.json()) as {
    access_token?: string;
    refresh_token?: string;
    expires_in?: number;
  };
  if (!body.access_token || !body.refresh_token) return null;
  return {
    accessToken: body.access_token,
    refreshToken: body.refresh_token,
    expiresAt: Date.now() + (body.expires_in ?? 60) * 1000,
  };
}

export function exchangeCode(code: string, verifier: string): Promise<Session | null> {
  return tokens({
    grant_type: "authorization_code",
    code,
    code_verifier: verifier,
    redirect_uri: redirectUri(),
  });
}

const inFlight = new Map<string, Promise<Session | null>>();

/** Refresh the session; concurrent requests with the same refresh token share one call. */
export function refresh(refreshToken: string): Promise<Session | null> {
  let pending = inFlight.get(refreshToken);
  if (!pending) {
    pending = tokens({ grant_type: "refresh_token", refresh_token: refreshToken }).finally(() =>
      inFlight.delete(refreshToken),
    );
    inFlight.set(refreshToken, pending);
  }
  return pending;
}

/** End the session at the identity provider (best effort). */
export async function endSession(refreshToken: string): Promise<void> {
  await post(endpoint("logout"), {
    client_id: serverConfig().clientId,
    refresh_token: refreshToken,
  }).catch(() => undefined);
}

/** A local path only, so a sign-in can never redirect to another site. */
export function safeReturnTo(value: string | null | undefined): string {
  if (!value || !value.startsWith("/") || value.startsWith("//") || value.includes("\\")) {
    return "/app";
  }
  return value;
}
