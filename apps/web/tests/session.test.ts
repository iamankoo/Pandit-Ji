// @vitest-environment node
import { NextRequest, NextResponse } from "next/server";
import { beforeEach, describe, expect, it, vi } from "vitest";

import { authorizationUrl, challengeOf, safeReturnTo } from "@/lib/server/oidc";
import { seal, unseal } from "@/lib/server/seal";
import { readSession, writeSession } from "@/lib/server/session";

beforeEach(() => vi.stubEnv("SESSION_SECRET", "test-secret-test-secret-test-secret"));

describe("sealed cookies", () => {
  it("round-trips, hides the value and rejects tampering and other keys", async () => {
    const sealed = await seal({ token: "very-secret-token" }, "k1".repeat(20));
    expect(sealed).not.toContain("very-secret-token");
    expect(await unseal(sealed, "k1".repeat(20))).toEqual({ token: "very-secret-token" });
    expect(await unseal(sealed, "k2".repeat(20))).toBeNull();
    const [iv, data] = sealed.split(".") as [string, string];
    const flipped = (data[0] === "A" ? "B" : "A") + data.slice(1);
    expect(await unseal(`${iv}.${flipped}`, "k1".repeat(20))).toBeNull();
    expect(await unseal("garbage", "k1".repeat(20))).toBeNull();
  });

  it("splits a large session over httpOnly cookies and reads it back", async () => {
    const session = { accessToken: "a".repeat(5000), refreshToken: "r".repeat(1000), expiresAt: 5 };
    const response = NextResponse.json({});
    await writeSession(response, session);
    const set = response.cookies.getAll().filter((c) => c.value);
    expect(set.length).toBeGreaterThan(1);
    expect(set.every((c) => c.httpOnly && c.sameSite === "lax" && c.value.length <= 3500)).toBe(
      true,
    );

    const request = new NextRequest("http://localhost:3000/app", {
      headers: { cookie: set.map((c) => `${c.name}=${c.value}`).join("; ") },
    });
    expect(await readSession(request)).toEqual(session);
  });

  it("requires a real secret in production", async () => {
    vi.stubEnv("SESSION_SECRET", "");
    vi.stubEnv("NODE_ENV", "production");
    const { sessionSecret } = await import("@/lib/server/config");
    expect(() => sessionSecret()).toThrow(/SESSION_SECRET/);
  });
});

describe("sign-in request", () => {
  it("uses the authorization code flow with an S256 challenge and no client secret", async () => {
    const url = new URL(await authorizationUrl({ state: "s", verifier: "v".repeat(43) }));
    expect(url.pathname).toBe("/realms/pandit-ji/protocol/openid-connect/auth");
    expect(url.searchParams.get("response_type")).toBe("code");
    expect(url.searchParams.get("client_id")).toBe("pandit-web");
    expect(url.searchParams.get("code_challenge_method")).toBe("S256");
    expect(url.searchParams.get("code_challenge")).toBe(await challengeOf("v".repeat(43)));
    expect(url.searchParams.has("client_secret")).toBe(false);
  });

  it("only returns to a local path", () => {
    expect(safeReturnTo("/app/kundli?x=1")).toBe("/app/kundli?x=1");
    for (const bad of [null, "", "https://evil.example", "//evil.example", "/\\evil.example"]) {
      expect(safeReturnTo(bad)).toBe("/app");
    }
  });
});
