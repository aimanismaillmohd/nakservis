# ADR 0003 — Mobile apps (Flutter)

- **Status:** Accepted
- **Date:** 2026-12-11

## Decisions
| Area | Decision | Reason |
|---|---|---|
| Framework | Flutter 3.50 (Dart 3.14), Material widgets from the `material_ui` package (the 3.50 default) | One codebase for Android and iOS; web build for quick previews |
| Shared code | `packages/nakservis_core`, a local package used by both apps: API client, models, sign-in session, theme, phone and code screens | Customer and Supplier sign in the same way; fix once |
| State | A `Session` (`ChangeNotifier`) shared through an `InheritedNotifier`; screens load their own data with `FutureBuilder` | Few screens in Sprint 1; no state-management library to learn yet. Revisit when booking adds live updates |
| Token storage | `flutter_secure_storage` (iOS Keychain, Android Keystore) | API tokens must not sit in plain storage |
| Navigation | `Navigator` with a root gate that picks Welcome / Profile setup / Home from the session | Signing in or out swaps the root screen; no router library needed yet |
| API address | Compile-time `--dart-define=API_BASE_URL`, default `http://127.0.0.1:8000/api/v1` | Different per environment; no secrets in the app |
| Design | Colours and type from the prototype and admin dashboard: teal `#0B7A65`, navy `#0F2A3D`, Plus Jakarta Sans (Google Fonts) | One look across the three apps |
| Phone check | The app normalises numbers with the same rule as the API (`+60`, mobile prefixes 10–19) before sending | Faster feedback; the API still validates |

## Open questions
- Bahasa Melayu app text (translations) — when, and who writes them.
- Bundle the font in the app instead of loading it from Google Fonts on first launch.
- App store names, bundle ids (`my.nakservis.*` for now) and icons.
