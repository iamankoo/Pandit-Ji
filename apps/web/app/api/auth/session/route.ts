import { NextResponse, type NextRequest } from "next/server";

import { readSession } from "@/lib/server/session";

export async function GET(request: NextRequest) {
  return NextResponse.json(
    { authenticated: (await readSession(request)) !== null },
    { headers: { "Cache-Control": "no-store" } },
  );
}
