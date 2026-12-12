# NAKservis! — Where we stopped (11 Dec 2026, Sprint 2)

## Links
| What | Link |
|---|---|
| Code on GitHub (private) | https://github.com/aimanismaillmohd/nakservis |
| Sprint 2 work (branch) | https://github.com/aimanismaillmohd/nakservis/tree/sprint-2/booking-matching |
| Clickable prototype of all 3 apps | https://claude.ai/artifact/KShRhHiEqf1MTx1UoStYu9 (private; use its Share button to show friends) |
| Admin dashboard (only while running on your Mac) | http://localhost:3000 |
| API health check (only while running on your Mac) | http://localhost:8000/api/health |
| Customer app in the browser (only while running on your Mac) | http://127.0.0.1:5173 |
| Supplier app in the browser (only while running on your Mac) | http://127.0.0.1:5174 |

## Status
| Part | Status |
|---|---|
| Sprint 0: tools, repo, Laravel API, PostgreSQL, health check | ✅ Done, on `main` |
| Sprint 1: API (phone OTP login, profiles, supplier verification, catalogue) | ✅ Done, on `main` |
| Sprint 1: Admin dashboard (Next.js) | ✅ Done, on `main` |
| Flutter installed on your Mac (3.50.1) | ✅ Done |
| Sprint 1: Customer app + Supplier app (Flutter) | ✅ Done, on `main` (pull requests #2 and #3) |
| Sprint 2: booking and supplier matching (API, both apps, admin) | ✅ Done, on branch `sprint-2/booking-matching` |

## Remaining steps, in order
1. ~~Merge `sprint-1/identity-catalogue` into `main`.~~ Done.
2. ~~Install Flutter and build the Customer app.~~ Done.
3. ~~Build the Supplier app.~~ Done.
4. ~~Sprint 2: booking and supplier matching.~~ Done, pull request #4 (rules in `docs/decisions/0004-booking-and-matching.md`).
5. ~~Areas for all of Malaysia.~~ Done: 161 districts, open or "coming soon", opened from the admin Areas page (`docs/decisions/0005-malaysia-districts.md`).
6. ~~Sprint 3: quotations, job progress and reviews.~~ Done (`docs/decisions/0006-quotations-and-jobs.md`). Payment is
   made in the app (step 7).
7. ~~In-app payment: FPX and Touch 'n Go only, no cash.~~ Done (`docs/decisions/0007-in-app-payment.md`). Works with a local
   test payment page until a payment gateway account is connected (step 9).
8. ~~In-app notifications~~ Done: a bell with an inbox in both apps (`docs/decisions/0009-in-app-notifications.md`).
   **Push to phones** (alerts while the app is closed) still needs your Firebase project (step 9).
9. **Going live: needs your own accounts** (Claude cannot sign up or pay for these). Then follow `docs/DEPLOY.md`;
   `php artisan nakservis:go-live-check` lists what is still missing:
   - **SMS provider** for login codes (today they only appear in `apps/api/storage/logs/laravel.log`).
   - **Hosting** for the API, PostgreSQL and the admin dashboard, with a domain and HTTPS.
   - **Firebase** project for push notifications (step 8).
   - **Apple Developer and Google Play** accounts, plus Xcode and the Android SDK on a Mac, to build and publish the phone apps.
     Until then the apps run in a browser (see "Run it on your Mac").
   - **Payment gateway** merchant account offering **both FPX and Touch 'n Go eWallet**. Steps in ADR 0007.
     (Commission is set: 25 % NAKservis!, 75 % supplier.)
   - The **PDPA review** of contact sharing and supplier documents.

## Decisions only you can make
- **Support contact** for the apps' Help screen: set `SUPPORT_PHONE` (WhatsApp), `SUPPORT_EMAIL` and `SUPPORT_HOURS` in `apps/api/.env`. Until then the screen says support details are coming.
- Which **SMS provider** sends login codes (until then codes appear only in `apps/api/storage/logs/laravel.log`, search `[OTP]`).
- Can one phone number be **both** customer and supplier? (Now: no.)
- Supplier **documents** (MyKad, SSM certificate) need a PDPA review before collecting them.
- **Contact sharing (PDPA):** after a supplier accepts, customer and supplier see each other's phone number, and the supplier sees the address. Confirm this in the PDPA review.
- Payment gateway (in-app payment is built, with 25 % commission; it runs on a test page until then).
- Which districts to **open next** (admin Areas page; each shows how many approved suppliers cover it). The Sabah and Sarawak district lists should be checked against the current gazettes.
- **Bahasa Melayu** is built (default language, English switch; ADR 0010). A native speaker should review the draft text before launch.
- To try the apps on a real iPhone/Android simulator you need **Xcode** (App Store, ~15 GB) or **Android Studio**. The browser preview works without them.
- Optional: install VS Code with `brew install --cask visual-studio-code`.

## How to start the apps again on your Mac
PostgreSQL starts by itself when the Mac starts. Open Terminal and run each of these in its own window:

```bash
cd nakservis/apps/api && php artisan serve
```

```bash
cd nakservis/apps/api && php artisan schedule:work    # closes expired supplier invitations every minute
```

```bash
cd nakservis/apps/admin && npm run dev
```

For the Customer and Supplier apps, one more window each:

```bash
cd nakservis/apps/customer && flutter run -d web-server --web-port 5173
```

```bash
cd nakservis/apps/supplier && flutter run -d web-server --web-port 5174
```

Then open http://localhost:3000 (admin), http://127.0.0.1:5173 (Customer app) or http://127.0.0.1:5174 (Supplier app). Admin sign-in: create one with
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
cd ../supplier && flutter pub get
```

In `apps/api/.env`, set `DB_USERNAME` to your Mac username (`aismail42`).

## How to continue with Claude
Open a new Claude Code session **in the cloned `nakservis` folder** and say:
> "Read docs/NEXT-STEPS.md and continue NAKservis from step 8."
