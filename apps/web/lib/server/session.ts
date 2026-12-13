// The signed-in session. Access and refresh tokens live only in encrypted httpOnly cookies, so
// browser JavaScript can never read them.

import type { NextRequest, NextResponse } from "next/server";

import { serverConfig, sessionSecret } from "./config";
import { seal, split, unseal } from "./seal";

export const SESSION_COOKIE = "pj_session";
const MAX_CHUNKS = 4;

export interface Session {
  accessToken: string;
  refreshToken: string;
  /** Epoch milliseconds at which the access token expires. */
  expiresAt: number;
}

export function cookieOptions(maxAgeSeconds: number) {
  return {
    httpOnly: true,
    sameSite: "lax" as const,
    secure: serverConfig().appUrl.startsWith("https://"),
    path: "/",
    maxAge: maxAgeSeconds,
  };
}

export async function readSession(request: NextRequest): Promise<Session | null> {
  let sealed = "";
  for (let i = 0; i < MAX_CHUNKS; i += 1) {
    const part = request.cookies.get(`${SESSION_COOKIE}.${i}`)?.value;
    if (!part) break;
    sealed += part;
  }
  return sealed ? unseal<Session>(sealed, sessionSecret()) : null;
}

export async function writeSession(response: NextResponse, session: Session): Promise<void> {
  const chunks = split(await seal(session, sessionSecret()));
  if (chunks.length > MAX_CHUNKS) throw new Error("The session does not fit in cookies.");
  // The identity provider's session limit (10 hours) bounds the refresh token.
  const options = cookieOptions(10 * 60 * 60);
  for (let i = 0; i < MAX_CHUNKS; i += 1) {
    const chunk = chunks[i];
    if (chunk) response.cookies.set(`${SESSION_COOKIE}.${i}`, chunk, options);
    else response.cookies.set(`${SESSION_COOKIE}.${i}`, "", cookieOptions(0));
  }
}

export function clearSession(response: NextResponse): void {
  for (let i = 0; i < MAX_CHUNKS; i += 1) {
    response.cookies.set(`${SESSION_COOKIE}.${i}`, "", cookieOptions(0));
  }
}
