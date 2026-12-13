import { NextResponse, type NextRequest } from "next/server";

import { sessionSecret } from "@/lib/server/config";
import { authorizationUrl, randomToken, safeReturnTo } from "@/lib/server/oidc";
import { seal } from "@/lib/server/seal";
import { cookieOptions } from "@/lib/server/session";

export async function GET(request: NextRequest) {
  const params = request.nextUrl.searchParams;
  const state = randomToken(16);
  const verifier = randomToken();
  const response = NextResponse.redirect(
    await authorizationUrl({ state, verifier, register: params.get("register") === "1" }),
  );
  response.cookies.set(
    "pj_tx",
    await seal(
      { state, verifier, returnTo: safeReturnTo(params.get("returnTo")) },
      sessionSecret(),
    ),
    cookieOptions(10 * 60),
  );
  return response;
}
