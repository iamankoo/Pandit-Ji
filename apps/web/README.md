# web

Pandit Ji web app: Next.js + React + TypeScript + Tailwind (`TECH_STACK.md` §"Client Stack"). It shows what the backend (`server/`, `/api/v1`) returns and calculates no astrology of its own.

## How sign-in and API calls work

The Next.js server is the only party that holds tokens. It runs the Authorization Code + PKCE flow against Keycloak, stores the session in encrypted `httpOnly` cookies, and forwards browser calls through `/api/backend/*`, which accepts only listed backend paths and refuses cross-site writes. `/app/*` requires a session, and pages are served with a nonce-based Content Security Policy (`proxy.ts`).

## Settings

Copy `.env.example` to `.env.local`. `SESSION_SECRET` (32+ random characters) is required in production. There is no client secret.

## Local development

Start the backend (see `server/README.md`), then:

```
npm install
npm run dev
```

The app is at `http://localhost:3000`, which the local Keycloak realm accepts as a redirect address.

## Checks

```
npm run typecheck
npm run lint
npm run format
npm test
npm run build
```

## Text

All interface text comes from `packages/i18n/` (English, Hindi, Hinglish). Edit there and run `python packages/i18n/build.py`; do not edit `lib/i18n/messages.json`.

## Known limitations

- Chat answers and report narration need a language model, which the current backend does not run.
- Payments are not implemented; the pricing shown is the documented plan.
- The privacy and terms pages are drafts that need legal review.
