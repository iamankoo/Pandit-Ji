// Cross-site request forgery guard for state-changing requests made with the session cookie.

import type { NextRequest } from "next/server";

import { serverConfig } from "./config";

export function sameOrigin(request: NextRequest): boolean {
  const site = request.headers.get("sec-fetch-site");
  if (site && site !== "same-origin") return false;
  const origin = request.headers.get("origin");
  return origin === new URL(serverConfig().appUrl).origin;
}
