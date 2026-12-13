// @vitest-environment node
import { NextRequest, NextResponse } from "next/server";
import { beforeEach, describe, expect, it, vi } from "vitest";

import { forward } from "@/lib/server/proxy-backend";
import { writeSession } from "@/lib/server/session";
import { proxy } from "@/proxy";

import { json } from "./helpers";

beforeEach(() => vi.stubEnv("SESSION_SECRET", "test-secret-test-secret-test-secret"));

async function cookie(expiresAt = Date.now() + 300_000): Promise<string> {
  const response = NextResponse.json({});
  await writeSession(response, { accessToken: "access-1", refreshToken: "refresh-1", expiresAt });
  return response.cookies
    .getAll()
    .filter((c) => c.value)
    .map((c) => `${c.name}=${c.value}`)
    .join("; ");
}

function request(
  path: string,
  init: { method?: string; headers?: Record<string, string>; body?: string } = {},
) {
  return new NextRequest(`http://localhost:3000${path}`, init);
}

const TOKENS = { access_token: "access-2", refresh_token: "refresh-2", expires_in: 300 };

describe("backend proxy", () => {
  it("refuses a request without a session", async () => {
    const fetch = vi.fn();
    vi.stubGlobal("fetch", fetch);
    const response = await forward(request("/api/backend/users/me"), ["users", "me"]);
    expect(response.status).toBe(401);
    expect(fetch).not.toHaveBeenCalled();
  });

  it("adds the access token and never returns it to the browser", async () => {
    const fetch = vi.fn().mockResolvedValue(json({ ok: true }));
    vi.stubGlobal("fetch", fetch);
    const response = await forward(
      request("/api/backend/birth-profiles?limit=5", { headers: { cookie: await cookie() } }),
      ["birth-profiles"],
    );
    expect(fetch.mock.calls[0]![0]).toBe("http://localhost:8000/api/v1/birth-profiles?limit=5");
    expect((fetch.mock.calls[0]![1] as RequestInit).headers).toSatisfy(
      (h: Headers) => h.get("authorization") === "Bearer access-1" && !h.has("cookie"),
    );
    expect(await response.text()).not.toContain("access-1");
    expect(response.headers.get("cache-control")).toBe("no-store");
  });

  it("serves only listed backend areas and clean path segments", async () => {
    vi.stubGlobal("fetch", vi.fn());
    const headers = { cookie: await cookie() };
    for (const path of [
      ["auth", "config"],
      ["ws", "chat"],
      ["users", ".."],
      ["users", "a/b"],
      [],
    ]) {
      const response = await forward(request("/api/backend/x", { headers }), path);
      expect(response.status, path.join("/")).toBe(404);
    }
  });

  it("refuses a state-changing request from another site", async () => {
    const fetch = vi.fn().mockResolvedValue(json({}));
    vi.stubGlobal("fetch", fetch);
    const session = await cookie();
    const attempts: Record<string, string>[] = [
      { cookie: session },
      { cookie: session, origin: "https://evil.example" },
      { cookie: session, origin: "http://localhost:3000", "sec-fetch-site": "cross-site" },
    ];
    for (const headers of attempts) {
      const response = await forward(
        request("/api/backend/users/me", { method: "DELETE", headers }),
        ["users", "me"],
      );
      expect(response.status).toBe(403);
    }
    expect(fetch).not.toHaveBeenCalled();
    const ok = await forward(
      request("/api/backend/memory", {
        method: "DELETE",
        headers: { cookie: session, origin: "http://localhost:3000" },
      }),
      ["memory"],
    );
    expect(ok.status).toBe(200);
  });

  it("renews an expiring token before calling and stores the new session", async () => {
    const fetch = vi
      .fn()
      .mockResolvedValueOnce(json(TOKENS))
      .mockResolvedValueOnce(json({ ok: true }));
    vi.stubGlobal("fetch", fetch);
    const response = await forward(
      request("/api/backend/users/me", { headers: { cookie: await cookie(Date.now() + 1000) } }),
      ["users", "me"],
    );
    expect(String(fetch.mock.calls[0]![0])).toContain("/protocol/openid-connect/token");
    expect((fetch.mock.calls[1]![1] as RequestInit).headers).toSatisfy(
      (h: Headers) => h.get("authorization") === "Bearer access-2",
    );
    expect(response.cookies.get("pj_session.0")?.value).toBeTruthy();
  });

  it("signs the browser out when the token is rejected and cannot be renewed", async () => {
    vi.stubGlobal(
      "fetch",
      vi
        .fn()
        .mockResolvedValueOnce(json({ error: { code: "unauthorized" } }, 401))
        .mockResolvedValueOnce(json({ error: "invalid_grant" }, 400)),
    );
    const response = await forward(
      request("/api/backend/users/me", { headers: { cookie: await cookie() } }),
      ["users", "me"],
    );
    expect(response.status).toBe(401);
    expect(response.cookies.get("pj_session.0")?.maxAge).toBe(0);
  });

  it("answers with a typed error when the backend is unreachable", async () => {
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new TypeError("ECONNREFUSED internal-host")));
    const response = await forward(
      request("/api/backend/users/me", { headers: { cookie: await cookie() } }),
      ["users", "me"],
    );
    expect(response.status).toBe(502);
    expect(await response.text()).not.toContain("internal-host");
  });
});

describe("page protection", () => {
  it("sends a signed-out visitor of an app page to sign in", async () => {
    const response = await proxy(request("/app/kundli"));
    const location = new URL(response.headers.get("location")!);
    expect(location.pathname).toBe("/api/auth/login");
    expect(location.searchParams.get("returnTo")).toBe("/app/kundli");
  });

  it("lets a signed-in visitor through with a nonce-based content policy", async () => {
    const response = await proxy(request("/app", { headers: { cookie: await cookie() } }));
    expect(response.headers.get("location")).toBeNull();
    const csp = response.headers.get("content-security-policy")!;
    expect(csp).toMatch(/script-src 'self' 'nonce-/);
    expect(csp).toContain("frame-ancestors 'none'");
  });

  it("leaves public pages open", async () => {
    expect((await proxy(request("/privacy"))).headers.get("location")).toBeNull();
  });
});
