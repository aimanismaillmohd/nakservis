# NAKservis! — Where we stopped (11 Dec 2026)

## Links
| What | Link |
|---|---|
| Code on GitHub (private) | https://github.com/aimanismaillmohd/nakservis |
| Customer app work (branch) | https://github.com/aimanismaillmohd/nakservis/tree/sprint-1/customer-app |
| Clickable prototype of all 3 apps | https://claude.ai/artifact/KShRhHiEqf1MTx1UoStYu9 (private; use its Share button to show friends) |
| Admin dashboard (only while running on your Mac) | http://localhost:3000 |
| API health check (only while running on your Mac) | http://localhost:8000/api/health |
| Customer app in the browser (only while running on your Mac) | http://127.0.0.1:5173 |

## Status
| Part | Status |
|---|---|
| Sprint 0: tools, repo, Laravel API, PostgreSQL, health check | ✅ Done, on `main` |
| Sprint 1: API (phone OTP login, profiles, supplier verification, catalogue) | ✅ Done, on `main` |
| Sprint 1: Admin dashboard (Next.js) | ✅ Done, on `main` |
| Flutter installed on your Mac (3.50.1) | ✅ Done |
| Sprint 1: Customer app (Flutter) + shared package `packages/nakservis_core` | ✅ Done, on branch `sprint-1/customer-app` |
| Sprint 1: Supplier app (Flutter) | ⬜ Not started |

## Remaining steps, in order
1. ~~Merge `sprint-1/identity-catalogue` into `main`.~~ Done.
2. ~~Install Flutter and build the Customer app.~~ Done. Merge `sprint-1/customer-app` into `main` (pull request on GitHub).
3. Build the **Supplier app** screens for Sprint 1 (reuse `packages/nakservis_core` for sign-in):
   phone + OTP login, business profile, services offered, weekly availability, submit for verification.
4. Then Sprint 2: booking and supplier matching.

## Decisions only you can make
- Which **SMS provider** sends login codes (until then codes appear only in `apps/api/storage/logs/laravel.log`, search `[OTP]`).
- Can one phone number be **both** customer and supplier? (Now: no.)
- Supplier **documents** (MyKad, SSM certificate) need a PDPA review before collecting them.
- Bahasa Melayu text for the apps: who writes the translations? (The app is English for now; the language choice is saved.)
- To try the apps on a real iPhone/Android simulator you need **Xcode** (App Store, ~15 GB) or **Android Studio**. The browser preview works without them.
- Optional: install VS Code with `brew install --cask visual-studio-code`.

## How to start the apps again on your Mac
PostgreSQL starts by itself when the Mac starts. Open Terminal and run, in two separate windows:

```bash
cd nakservis/apps/api && php artisan serve
```

```bash
cd nakservis/apps/admin && npm run dev
```

For the Customer app, a third window:

```bash
cd nakservis/apps/customer && flutter run -d web-server --web-port 5173
```

Then open http://localhost:3000 (admin) or http://127.0.0.1:5173 (Customer app). Admin sign-in: create one with
`php artisan nakservis:create-admin you@example.com "Your Name"` inside `apps/api`.

## If the project folder is gone
The working folder was temporary. Get the code back from GitHub:

```bash
git clone https://github.com/aimanismaillmohd/nakservis.git
cd nakservis
cd apps/api && composer install && cp .env.example .env && php artisan key:generate
php artisan migrate --seed && php artisan db:seed --class=DemoSeeder
cd ../admin && npm install && cp .env.example .env.local
cd ../customer && flutter pub get
```

In `apps/api/.env`, set `DB_USERNAME` to your Mac username (`aismail42`).

## How to continue with Claude
Open a new Claude Code session **in the cloned `nakservis` folder** and say:
> "Read docs/NEXT-STEPS.md and continue NAKservis from step 3."
