import type { NextRequest } from "next/server";

import { forward } from "@/lib/server/proxy-backend";

async function handle(request: NextRequest, context: { params: Promise<{ path: string[] }> }) {
  return forward(request, (await context.params).path);
}

export { handle as DELETE, handle as GET, handle as PATCH, handle as POST, handle as PUT };
