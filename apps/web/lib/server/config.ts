// Server-only settings, read from the environment (see .env.example). No client secret exists:
// the web client is a public OIDC client using Authorization Code with PKCE.

function env(name: string, fallback: string): string {
  const value = process.env[name];
  return value && value.trim() ? value.trim().replace(/\/+$/, "") : fallback;
}

export function serverConfig() {
  return {
    appUrl: env("APP_URL", "http://localhost:3000"),
    apiBaseUrl: env("API_BASE_URL", "http://localhost:8000"),
    issuer: env("OIDC_ISSUER", "http://localhost:8081/realms/pandit-ji"),
    clientId: env("OIDC_CLIENT_ID", "pandit-web"),
  };
}

export function sessionSecret(): string {
  const secret = process.env.SESSION_SECRET;
  if (secret && secret.length >= 32) return secret;
  if (process.env.NODE_ENV === "production") {
    throw new Error("SESSION_SECRET (at least 32 characters) is required in production.");
  }
  return "development-only-session-secret-not-for-production";
}
