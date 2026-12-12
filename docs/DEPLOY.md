# Going live: deploying NAKservis!

Use this once you have hosting, a domain, an SMS provider and a payment gateway (see `NEXT-STEPS.md`, step 9).
Every secret goes in the server's `.env` files only, never in git.

## What runs where
| Part | What it needs | Example address |
|---|---|---|
| API (Laravel) | PHP 8.5 with the `pgsql` extension, Composer, a web server (nginx or Apache) pointing at `apps/api/public`, HTTPS | `https://api.example.my` |
| Database | PostgreSQL 17, daily backups | private to the API server |
| Scheduler | A cron entry on the API server (below). Closes expired invitations and unfinished payments | — |
| Admin dashboard (Next.js) | Node.js 22+, HTTPS | `https://admin.example.my` |
| Customer and Supplier apps | Phone builds through the App Store and Google Play (Apple and Google developer accounts). The web builds can be hosted as static files meanwhile | `https://app.example.my`, `https://supplier.example.my` |

## 1. API
```bash
cd apps/api
composer install --no-dev --optimize-autoloader
cp .env.example .env            # then edit .env (below)
php artisan key:generate        # once; keep a copy of APP_KEY somewhere safe
php artisan migrate --force
php artisan db:seed --force     # services and all districts (no user accounts)
php artisan nakservis:create-admin you@example.com "Your Name"
php artisan config:cache && php artisan route:cache
```

In `apps/api/.env` set at least:

| Setting | Value |
|---|---|
| `APP_ENV` / `APP_DEBUG` | `production` / `false` |
| `APP_URL` | `https://api.example.my` |
| `DB_*` | the PostgreSQL database and a user with a strong password |
| `OTP_DRIVER` | your SMS provider (code: add an `OtpSender` for it) |
| `PAYMENT_DRIVER` and the provider's keys | your gateway (code: add a `PaymentGateway`, ADR 0007). Its callback URL is `https://api.example.my/api/v1/payments/callback/{provider}` |
| `PLATFORM_COMMISSION_PERCENT` | `25` |
| `SUPPORT_PHONE`, `SUPPORT_EMAIL`, `SUPPORT_HOURS` | shown on the apps' Help screen |
| `GOOGLE_*` | only if admins sign in with Google (ADR 0008) |

Scheduler (crontab of the user that runs the API):
```
* * * * * cd /path/to/apps/api && php artisan schedule:run >> /dev/null 2>&1
```

Then run the check; it lists anything still missing and must end with "Ready to go live":
```bash
php artisan nakservis:go-live-check
```
The API also refuses to start with the test payment page or log-only login codes when `APP_ENV=production`.

## 2. Admin dashboard
```bash
cd apps/admin
npm ci
NAKSERVIS_API_URL=https://api.example.my/api/v1 npm run build
NAKSERVIS_API_URL=https://api.example.my/api/v1 npm start      # behind HTTPS, e.g. with a process manager
```
Open districts on the Areas page before inviting customers.

## 3. Customer and Supplier apps
Point the apps at the live API when building:
```bash
cd apps/customer   # and the same in apps/supplier
flutter build web --release --dart-define=API_BASE_URL=https://api.example.my/api/v1      # static files in build/web
flutter build appbundle --release --dart-define=API_BASE_URL=https://api.example.my/api/v1 # Google Play (Android SDK)
flutter build ipa --release --dart-define=API_BASE_URL=https://api.example.my/api/v1       # App Store (Xcode)
```
Store listings need a privacy policy that matches the PDPA review.

## After launch
- Check the admin overview daily: suppliers waiting for verification, payouts due, refunds to make.
- Make each payout by bank transfer, then record it on Payouts & refunds; make refunds in the gateway's dashboard and record them there too.
- Keep database backups and test restoring one.
