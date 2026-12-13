// The life areas with their own screen, by the backend's domain identifiers.
export const DOMAINS = [
  "CAREER",
  "LOVE",
  "MARRIAGE",
  "EDUCATION",
  "FINANCE",
  "TRAVEL",
  "PERSONAL_LIFE",
];

/** Areas about relationships ask for an explicit adult confirmation; age is never inferred. */
export const ADULT_DOMAINS = new Set(["LOVE", "MARRIAGE"]);
