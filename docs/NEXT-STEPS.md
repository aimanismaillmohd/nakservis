# NAKservis! — Where we stopped (6 Dec 2026)

## Links
| What | Link |
|---|---|
| Code on GitHub (private) | https://github.com/aimanismaillmohd/nakservis |
| Sprint 1 work (draft branch) | https://github.com/aimanismaillmohd/nakservis/tree/sprint-1/identity-catalogue |
| Clickable prototype of all 3 apps | https://claude.ai/artifact/KShRhHiEqf1MTx1UoStYu9 (private; use its Share button to show friends) |
| Admin dashboard (only while running on your Mac) | http://localhost:3000 |
| API health check (only while running on your Mac) | http://localhost:8000/api/health |

## Status
| Part | Status |
|---|---|
| Sprint 0: tools, repo, Laravel API, PostgreSQL, health check | ✅ Done, on `main` |
| Sprint 1: API (phone OTP login, profiles, supplier verification, catalogue) | ✅ Done, on branch `sprint-1/identity-catalogue` |
| Sprint 1: Admin dashboard (Next.js) | ✅ Done, same branch |
| Sprint 1: Customer app (Flutter) | ⬜ Not started |
| Sprint 1: Supplier app (Flutter) | ⬜ Not started |
| Branch merged into `main` | ⬜ Not yet (open a pull request on GitHub when ready) |

## Remaining steps, in order
1. Merge `sprint-1/identity-catalogue` into `main` (pull request on GitHub).
2. Install Flutter (large, several GB) and build the **Customer app** screens for Sprint 1:
   welcome, phone + OTP login, profile, home, categories, services.
3. Build the **Supplier app** screens for Sprint 1:
   phone + OTP login, business profile, services offered, weekly availability, submit for verification.
4. Then Sprint 2: booking and supplier matching.

## Decisions only you can make
- Which **SMS provider** sends login codes (until then codes appear only in `apps/api/storage/logs/laravel.log`, search `[OTP]`).
- Can one phone number be **both** customer and supplier? (Now: no.)
- Supplier **documents** (MyKad, SSM certificate) need a PDPA review before collecting them.
- Optional: install VS Code with `brew install --cask visual-studio-code`.

## How to start the apps again on your Mac
PostgreSQL starts by itself when the Mac starts. Open Terminal and run, in two separate windows:

```bash
cd nakservis/apps/api && php artisan serve
```

```bash
cd nakservis/apps/admin && npm run dev
```

Then open http://localhost:3000. Admin sign-in: create one with
`php artisan nakservis:create-admin you@example.com "Your Name"` inside `apps/api`.

## If the project folder is gone
The working folder was temporary. Get the code back from GitHub:

```bash
git clone https://github.com/aimanismaillmohd/nakservis.git
cd nakservis && git switch sprint-1/identity-catalogue
cd apps/api && composer install && cp .env.example .env && php artisan key:generate
php artisan migrate --seed && php artisan db:seed --class=DemoSeeder
cd ../admin && npm install && cp .env.example .env.local
```

In `apps/api/.env`, set `DB_USERNAME` to your Mac username (`aismail42`).

## How to continue with Claude
Open a new Claude Code session **in the cloned `nakservis` folder** and say:
> "Read docs/NEXT-STEPS.md and continue NAKservis from step 1."
