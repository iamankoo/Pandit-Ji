import { NextResponse, type NextRequest } from "next/server";

import { serverConfig, sessionSecret } from "@/lib/server/config";
import { exchangeCode, safeReturnTo } from "@/lib/server/oidc";
import { unseal } from "@/lib/server/seal";
import { cookieOptions, writeSession } from "@/lib/server/session";

interface Transaction {
  state: string;
  verifier: string;
  returnTo: string;
}

export async function GET(request: NextRequest) {
  const { appUrl } = serverConfig();
  const params = request.nextUrl.searchParams;
  const sealed = request.cookies.get("pj_tx")?.value;
  const tx = sealed ? await unseal<Transaction>(sealed, sessionSecret()) : null;
  const code = params.get("code");

  let response: NextResponse;
  const session =
    tx && code && params.get("state") === tx.state
      ? await exchangeCode(code, tx.verifier).catch(() => null)
      : null;
  if (tx && session) {
    response = NextResponse.redirect(`${appUrl}${safeReturnTo(tx.returnTo)}`);
    await writeSession(response, session);
  } else {
    response = NextResponse.redirect(`${appUrl}/?signin=failed`);
  }
  response.cookies.set("pj_tx", "", cookieOptions(0));
  return response;
}
