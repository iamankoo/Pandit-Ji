# mobile

Pandit Ji mobile app: Flutter/Dart for Android and iOS (`TECH_STACK.md` §"Client Stack"). It shows what the backend (`server/`, `/api/v1`) returns and calculates no astrology of its own.

## Settings

Set at build time with `--dart-define`. No client secret exists: the OIDC client is public and uses Authorization Code with PKCE.

| Name | Debug default | Release |
| --- | --- | --- |
| `API_BASE_URL` | `http://localhost:8000` | required, `https` |
| `OIDC_ISSUER` | `http://localhost:8081/realms/pandit-ji` | required, `https` |
| `OIDC_CLIENT_ID` | `pandit-web` | same |

Sign-in returns to `pandit-ji://auth/callback`. Screens open from `pandit-ji://app/<name>`, for example `pandit-ji://app/kundli`. Tokens are kept in the platform's secure storage.

## Run on an Android phone

Enable USB debugging, attach the phone, start the backend (see `server/README.md`), then let the phone reach the backend's ports:

```
adb devices
adb reverse tcp:8000 tcp:8000
adb reverse tcp:8081 tcp:8081
flutter run
```

## Checks

```
flutter analyze
dart format --set-exit-if-changed lib test
flutter test
flutter build apk --debug
```

`test/fixtures/` holds responses recorded from the backend with synthetic birth details.

`test/live_backend_test.dart` drives the real screens against a running backend and local Keycloak realm. It is skipped unless its settings are given; the command is at the top of the file.

## Look

A night-sky and gold theme (`lib/ui/theme.dart`), taken from the artwork in the repository's `assets/`. The web app uses the same palette. Icons, launch images and the bundled artwork are generated from those files by `python scripts/brand_assets.py`; do not edit them by hand. The daily horoscope and festivals in the mock-up are not built, because the backend has no such content.

## Text

All interface text comes from `packages/i18n/` (English, Hindi, Hinglish). Edit there and run `python packages/i18n/build.py`; do not edit `assets/i18n/messages.json`.

## Known limitations

- A place is chosen from a city list or typed as coordinates; the app does not read the device's location.
- Chat answers and report narration need a language model, which the current backend does not run.
- Release signing and store packaging are not configured (release builds use debug keys).
- iOS is built in CI without code signing and has not been run on a device.
