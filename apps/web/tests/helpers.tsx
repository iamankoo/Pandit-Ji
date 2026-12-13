import { render } from "@testing-library/react";
import type { ReactElement } from "react";
import { vi } from "vitest";

import { AppDataProvider } from "@/components/app-context";
import { I18nProvider } from "@/components/i18n";
import type { BirthProfile, User } from "@/lib/api/types";
import type { Locale } from "@/lib/i18n/core";

export const USER: User = {
  id: "u1",
  display_name: "Asha",
  locale: "en",
  memory_consent: false,
  notification_consent: false,
  analytics_consent: false,
  created_at: "2026-01-01T00:00:00Z",
};

export function profile(overrides: Partial<BirthProfile> = {}): BirthProfile {
  return {
    id: "11111111-1111-1111-1111-111111111111",
    label: "Self",
    birth_date: "1992-04-15",
    birth_time: "07:35:00",
    time_precision: "exact",
    time_uncertainty_seconds: null,
    timezone: "Asia/Kolkata",
    latitude: 28.6139,
    longitude: 77.209,
    altitude_m: 0,
    place_label: "Delhi",
    disambiguation: "strict",
    birth_utc: "1992-04-15T02:05:00Z",
    version: 1,
    created_at: "2026-01-01T00:00:00Z",
    updated_at: "2026-01-01T00:00:00Z",
    ...overrides,
  };
}

export function renderApp(
  ui: ReactElement,
  { profiles = [profile()], locale = "en" as Locale, user = USER } = {},
) {
  return render(
    <I18nProvider initial={locale}>
      <AppDataProvider
        value={{
          user,
          profiles,
          profile: profiles[0] ?? null,
          selectProfile: vi.fn(),
          reloadProfiles: vi.fn(),
          reloadUser: vi.fn(),
        }}
      >
        {ui}
      </AppDataProvider>
    </I18nProvider>,
  );
}

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" },
  });
}
