// The parts of the backend's responses the web app renders, written from the Phase 18 schemas and
// real responses. Fields the app does not show are left out.

export interface User {
  id: string;
  display_name: string | null;
  locale: string;
  memory_consent: boolean;
  notification_consent: boolean;
  analytics_consent: boolean;
  created_at: string;
}

export type TimePrecision = "exact" | "minute" | "approximate" | "unknown";

export interface BirthProfileInput {
  label: string;
  birth_date: string;
  birth_time: string | null;
  time_precision: TimePrecision;
  time_uncertainty_seconds: number | null;
  timezone: string;
  latitude: number;
  longitude: number;
  altitude_m: number;
  place_label: string | null;
  disambiguation: "strict" | "earlier" | "later";
}

export interface BirthProfile extends BirthProfileInput {
  id: string;
  birth_utc: string | null;
  version: number;
  created_at: string;
  updated_at: string;
}

export interface Page<T> {
  items: T[];
  total: number;
  limit: number;
  offset: number;
}

export interface ChartHouse {
  house: number;
  rashi: string;
  lord: string;
}

export interface ChartPlanet {
  body: string;
  rashi: string;
  house: number;
  house_lord: string;
}

export interface Chart {
  label: string;
  varga: number;
  ascendant_rashi: string;
  houses: ChartHouse[];
  planets: ChartPlanet[];
}

export interface KundliPlanet {
  body: string;
  longitude: number;
  rashi: string;
  degree_in_sign: number;
  house: number;
  dignity: string | null;
  retrograde: boolean;
  combust: boolean | null;
  nakshatra: { nakshatra: string; lord: string; pada: number; near_boundary: boolean };
}

export interface KundliResponse {
  profile_id: string;
  time_precision: TimePrecision;
  birth_time_uncertainty_seconds: number | null;
  kundli: {
    charts: Record<string, Chart>;
    chandra_chart: Chart;
    planets: KundliPlanet[];
    houses: ChartHouse[];
    lagna: { rashi: string; degree_in_sign: number };
    metadata: {
      engine_version: string;
      standards_version: string;
      house_system: string;
    };
    astronomical: {
      metadata: {
        ephemeris_mode: string;
        calculation_config: { ayanamsa: string; node_convention: string; zodiac: string };
      };
    };
  };
}

export interface DashaPeriod {
  period_id: string;
  parent_id: string | null;
  level: "mahadasha" | "antardasha" | "pratyantar";
  lord: string;
  start_utc: string;
  end_utc: string;
  truncated_at_birth: boolean;
}

export type DashaResponse =
  | { status: "not_evaluable"; reason_code: string }
  | {
      status?: undefined;
      at_utc: string;
      current: Partial<Record<DashaPeriod["level"], DashaPeriod>>;
      facts: { periods: DashaPeriod[]; precision: string; warnings: string[] };
    };

export interface Transitions {
  status?: "not_evaluable";
  transitions: DashaPeriod[];
}

export interface TransitResponse {
  interpretation: { provided: boolean; reason: string };
  facts: {
    status: string;
    snapshot: {
      at_utc: string;
      states: {
        body: string;
        sign: string;
        degree_in_sign: number;
        nakshatra: string;
        pada: number;
        retrograde: boolean;
        house_from_moon: number | null;
      }[];
      contacts: {
        transit_body: string;
        natal_body: string;
        kind: string;
        transit_sign: string;
      }[];
      sade_sati: { in_band: boolean; phase: string | null } | null;
    } | null;
    warnings: string[];
  };
}

export interface Instant {
  utc: string;
  local: string;
}

export interface PanchangElement {
  name: string;
  start: Instant;
  end: Instant;
  current_at_sunrise: boolean;
}

export interface PanchangResponse {
  panchang: {
    date: string;
    timezone: string;
    status: string;
    reason: string | null;
    sunrise: { instant: Instant | null; status: string };
    sunset: { instant: Instant | null; status: string };
    moonrise: { instant: Instant | null; status: string };
    moonset: { instant: Instant | null; status: string };
    vara: { weekday: string; lord: string } | null;
    tithis: (PanchangElement & { index: number })[];
    tithi_at_sunrise: { paksha: string; name: string } | null;
    nakshatras: PanchangElement[];
    yogas: PanchangElement[];
    karanas: PanchangElement[];
    lunar_month: { amanta_month: string; purnimanta_month: string; paksha: string } | null;
    day_parts: { kind: string; period: string; start: Instant; end: Instant }[];
    not_implemented: { item: string; reason: string }[];
    warnings: string[];
  };
}

export interface MuhurtaResponse {
  muhurta: {
    purpose: string;
    timezone: string;
    days_not_evaluable: string[];
    notes: string[];
    windows: {
      start: Instant;
      end: Instant;
      facts_at_midpoint: { tithi: string; nakshatra: string; weekday: string; lagna_sign: string };
      summary: { favourable: number; middling: number; not_evaluable: number };
    }[];
  };
}

export interface EvidenceReference {
  evidence_id: string;
  kind: string;
  bundle_ref: string;
}

export interface Claim {
  claim_id: string;
  text: string;
  claim_type: string;
  references: EvidenceReference[];
  verified_by: string | null;
}

export interface ChatAnswer {
  status: "completed" | "degraded" | "refused" | "insufficient_evidence" | "failed";
  language_user_message: string | null;
  claims: Claim[];
  disclaimers: string[];
  life_domain: string | null;
  verification: { release_action: string; released: string };
  error_code: string | null;
  conversation_id: string | null;
}

export interface ReportSection {
  domain: string;
  support: string;
  status: string;
  reasons: string[];
  policy_flags: string[];
  evidence_count: number;
  narration: { state: string; claims: Claim[]; reason?: string };
}

export interface Report {
  id: string;
  profile_id: string;
  status: "pending" | "ready" | "failed";
  domains: string[];
  created_at: string | null;
  job_id?: string;
  content?: { generated_at: string; sections: ReportSection[]; disclaimer: string };
}

export interface Job {
  id: string;
  status: "queued" | "running" | "retrying" | "succeeded" | "failed";
  error_code: string | null;
}

export interface NumerologyItem {
  item_id: string;
  status: string;
  reason: string | null;
  reduction: { value: number; compound: number | null } | null;
}

export interface NumerologyResponse {
  numerology: {
    system: string;
    moolank: NumerologyItem | null;
    bhagyank: NumerologyItem | null;
    name_number: {
      status: string;
      reduction: { value: number } | null;
      reason: string | null;
    } | null;
    date_numbers: NumerologyItem[];
  };
}

export interface CompatibilityResponse {
  compatibility: {
    status: string;
    reason: string | null;
    system: string;
    factors: {
      factor_id: string;
      name: string;
      status: string;
      points: number | null;
      max_points: number | null;
      classification: string | null;
      reason: string | null;
      note: string;
    }[];
    doshas: { dosha_id: string; name: string; state: string; reason: string | null }[];
    ashtakoot_total: {
      status: string;
      points: number | null;
      max_points: number;
      missing_factors: string[];
    } | null;
    porutham_summary: Record<string, unknown> | null;
  };
}

export interface MemoryItem {
  kind: string;
  key: string;
  value: { text?: string } & Record<string, unknown>;
}

export interface ScheduledNotification {
  id: string;
  topic: string;
  message: string;
  scheduled_for: string;
  status: string;
}
