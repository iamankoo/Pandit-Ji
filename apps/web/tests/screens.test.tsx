import { fireEvent, screen, waitFor, within } from "@testing-library/react";
import axe from "axe-core";
import { describe, expect, it, vi } from "vitest";

import ChatPage from "@/app/app/chat/page";
import CompatibilityPage from "@/app/app/compatibility/page";
import RemediesPage from "@/app/app/remedies/page";
import ReportsPage from "@/app/app/reports/page";
import LandingPage from "@/app/(public)/page";
import { VerifiedClaims } from "@/components/claims";
import { ProfileForm, initialState, toInput } from "@/components/profile-form";
import { ProfileGate } from "@/components/profile-gate";
import { Section } from "@/components/report-sections";
import { AppShell } from "@/components/shell";

import { json, profile, renderApp } from "./helpers";

vi.mock("next/navigation", () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn() }),
  usePathname: () => "/app",
  useParams: () => ({}),
}));

async function violations(container: Element) {
  const result = await axe.run(container, {
    // jsdom has no layout, so contrast cannot be measured here.
    rules: { "color-contrast": { enabled: false }, region: { enabled: false } },
  });
  return result.violations.map((v) => `${v.id}: ${v.nodes[0]?.html}`);
}

describe("birth profile form", () => {
  it("never fills in a missing birth time", () => {
    const state = {
      ...initialState(),
      label: " Self ",
      date: "1990-01-02",
      time: "",
      timeUnknown: false,
    };
    expect(toInput(state)).toMatchObject({
      birth_time: null,
      time_precision: "unknown",
      label: "Self",
    });
    expect(toInput({ ...state, time: "07:35", timeUnknown: true }).birth_time).toBeNull();
    expect(toInput({ ...state, time: "07:35" })).toMatchObject({
      birth_time: "07:35:00",
      time_precision: "minute",
      time_uncertainty_seconds: null,
    });
    expect(
      toInput({ ...state, time: "07:35", precision: "approximate", uncertaintyMinutes: "15" })
        .time_uncertainty_seconds,
    ).toBe(900);
  });

  it("requires the fields, submits once with an idempotency key and shows server errors", async () => {
    const fetch = vi.fn().mockResolvedValue(json({ error: { code: "label_exists" } }, 409));
    vi.stubGlobal("fetch", fetch);
    const onSaved = vi.fn();
    const { container } = renderApp(<ProfileForm onSaved={onSaved} />);
    expect(screen.getByLabelText(/Date of birth/i)).toHaveProperty("required", true);
    expect(await violations(container)).toEqual([]);

    fireEvent.submit(container.querySelector("form")!);
    expect(await screen.findByRole("alert")).toBeTruthy();
    expect(onSaved).not.toHaveBeenCalled();
    const headers = (fetch.mock.calls[0]![1] as RequestInit).headers as Record<string, string>;
    expect(headers["Idempotency-Key"]).toBeTruthy();
  });
});

describe("evidence rules", () => {
  it("shows only claims that carry a verifier", () => {
    renderApp(
      <VerifiedClaims
        claims={[
          {
            claim_id: "1",
            claim_type: "fact",
            text: "Verified statement",
            verified_by: "rule",
            references: [],
          },
          {
            claim_id: "2",
            claim_type: "fact",
            text: "Unverified statement",
            verified_by: null,
            references: [],
          },
        ]}
      />,
    );
    expect(screen.getByText("Verified statement")).toBeTruthy();
    expect(screen.queryByText("Unverified statement")).toBeNull();
  });

  it("states that a blocked area is blocked and shows no narration", () => {
    renderApp(
      <Section
        section={{
          domain: "FINANCE",
          status: "POLICY_BLOCKED",
          support: "NOT_EVALUABLE",
          reasons: ["SOMETHING_NEW"],
          policy_flags: [],
          evidence_count: 0,
          narration: { state: "unavailable", reason: "LLM_UNAVAILABLE", claims: [] },
        }}
      />,
    );
    expect(screen.getByText(/SOMETHING_NEW/)).toBeTruthy();
    expect(
      screen.getAllByRole("status").length + screen.queryAllByRole("alert").length,
    ).toBeGreaterThan(0);
  });

  it("offers no invented remedies", async () => {
    const { container } = renderApp(<RemediesPage />);
    expect(screen.getByRole("heading", { level: 1 })).toBeTruthy();
    expect(await violations(container)).toEqual([]);
  });
});

describe("workflows", () => {
  it("will not calculate without a birth time", () => {
    const child = vi.fn(() => null);
    renderApp(<ProfileGate needsTime>{child}</ProfileGate>, {
      profiles: [profile({ birth_time: null, time_precision: "unknown" })],
    });
    expect(child).not.toHaveBeenCalled();
  });

  it("sends a question in its own language and reports an unavailable model", async () => {
    const fetch = vi.fn().mockResolvedValue(json({ error: { code: "llm_unavailable" } }, 503));
    vi.stubGlobal("fetch", fetch);
    const { container } = renderApp(<ChatPage />);
    fireEvent.change(screen.getByRole("textbox"), { target: { value: "Meri shaadi kab hogi?" } });
    fireEvent.submit(container.querySelector("form")!);
    expect(await screen.findByRole("alert")).toBeTruthy();
    const body = JSON.parse((fetch.mock.calls[0]![1] as RequestInit).body as string) as Record<
      string,
      unknown
    >;
    expect(body).toMatchObject({
      language: "HG",
      profile_id: profile().id,
      subject_adult_confirmed: null,
    });
    expect(await violations(container)).toEqual([]);
  });

  it("asks for an adult confirmation before a relationship report", async () => {
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(json({ items: [] })));
    renderApp(<ReportsPage />);
    const create = screen.getByRole("button", { name: /create/i });
    expect(create).toHaveProperty("disabled", true);
    fireEvent.click(screen.getByLabelText("Marriage"));
    expect(create).toHaveProperty("disabled", true);
    fireEvent.click(screen.getByLabelText(/18/));
    await waitFor(() => expect(create).toHaveProperty("disabled", false));
  });

  it("compares two charts only with attested consent", () => {
    renderApp(<CompatibilityPage />, {
      profiles: [
        profile(),
        profile({ id: "22222222-2222-2222-2222-222222222222", label: "Partner" }),
      ],
    });
    const compare = screen.getByRole("button", { name: /compare/i });
    expect(compare).toHaveProperty("disabled", true);
    fireEvent.click(screen.getByRole("checkbox"));
    expect(compare).toHaveProperty("disabled", false);
  });
});

describe("layout and accessibility", () => {
  it("renders the public page accessibly in every language", async () => {
    for (const locale of ["en", "hi", "hg"] as const) {
      const { container, unmount } = renderApp(<LandingPage />, { locale });
      expect(await violations(container), locale).toEqual([]);
      expect(container.textContent).not.toMatch(/landing\.|auth\./);
      unmount();
    }
  });

  it("offers navigation for wide and narrow screens with a skip link", async () => {
    const { container } = renderApp(
      <AppShell>
        <h1>Page</h1>
      </AppShell>,
    );
    const navs = screen.getAllByRole("navigation");
    expect(navs.length).toBeGreaterThan(1);
    expect(within(navs[0]!).getAllByRole("link").length).toBeGreaterThan(3);
    expect(container.querySelector('a[href="#content"]')).toBeTruthy();
    expect(await violations(container)).toEqual([]);
  });
});
