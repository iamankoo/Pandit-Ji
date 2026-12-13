// @vitest-environment node
import { describe, expect, it, vi } from "vitest";

import { api, ApiError, errorKey } from "@/lib/api/client";

import { json } from "./helpers";

describe("API client", () => {
  it("returns data and turns an error body into a typed error", async () => {
    vi.stubGlobal(
      "fetch",
      vi
        .fn()
        .mockResolvedValueOnce(json({ a: 1 }))
        .mockResolvedValueOnce(
          json({ error: { code: "label_exists", message: "x", request_id: "r1" } }, 409),
        ),
    );
    expect(await api("users/me")).toEqual({ a: 1 });
    const error = await api("birth-profiles", { method: "POST", body: {} }).catch(
      (e: unknown) => e,
    );
    expect(error).toBeInstanceOf(ApiError);
    expect((error as ApiError).requestId).toBe("r1");
    expect(errorKey(error)).toBe("error.labelExists");
    expect(errorKey(new Error("boom"))).toBe("error.generic");
  });

  it("repeats a failed read once and never repeats a write", async () => {
    const fetch = vi
      .fn()
      .mockRejectedValueOnce(new TypeError("down"))
      .mockResolvedValue(json({ ok: 1 }));
    vi.stubGlobal("fetch", fetch);
    expect(await api("users/me")).toEqual({ ok: 1 });
    expect(fetch).toHaveBeenCalledTimes(2);

    fetch.mockReset().mockRejectedValue(new TypeError("down"));
    await expect(api("reports", { method: "POST", body: {} })).rejects.toMatchObject({
      code: "network",
    });
    expect(fetch).toHaveBeenCalledTimes(1);
  });

  it("does not repeat an unavailable language model", async () => {
    const fetch = vi.fn().mockResolvedValue(json({ error: { code: "llm_unavailable" } }, 503));
    vi.stubGlobal("fetch", fetch);
    await expect(api("chat")).rejects.toMatchObject({ code: "llm_unavailable" });
    expect(fetch).toHaveBeenCalledTimes(1);
  });
});
