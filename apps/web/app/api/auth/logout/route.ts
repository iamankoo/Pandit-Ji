import { NextResponse, type NextRequest } from "next/server";

import { serverConfig } from "@/lib/server/config";
import { sameOrigin } from "@/lib/server/guard";
import { endSession } from "@/lib/server/oidc";
import { clearSession, readSession } from "@/lib/server/session";

export async function POST(request: NextRequest) {
  if (!sameOrigin(request)) return new NextResponse(null, { status: 403 });
  const { apiBaseUrl } = serverConfig();
  const session = await readSession(request);
  if (session) {
    // Revoke the access token at the backend, then end the identity-provider session.
    await fetch(`${apiBaseUrl}/api/v1/auth/logout`, {
      method: "POST",
      headers: { Authorization: `Bearer ${session.accessToken}` },
      signal: AbortSignal.timeout(10_000),
    }).catch(() => undefined);
    await endSession(session.refreshToken);
  }
  const response = new NextResponse(null, { status: 204 });
  clearSession(response);
  return response;
}
