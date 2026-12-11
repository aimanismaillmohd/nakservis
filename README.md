# NAKservis!

Service marketplace platform: Customer App, Supplier App, Admin Dashboard and a REST API.

| Path | What | Stack |
|---|---|---|
| `apps/api` | Backend REST API | Laravel 13, PHP 8.5, PostgreSQL 17 |
| `apps/customer` | Customer mobile app | Flutter 3.50 — see [apps/customer/README.md](apps/customer/README.md) |
| `apps/supplier` | Supplier mobile app | Flutter 3.50 — see [apps/supplier/README.md](apps/supplier/README.md) |
| `packages/nakservis_core` | Shared Flutter code (API client, sign-in, theme) | Dart |
| `apps/admin` | Admin dashboard | Next.js 16 — see [apps/admin/README.md](apps/admin/README.md) |
| `docs/` | Architecture, database, decisions (ADRs) | Markdown |
| `infrastructure/` | Deployment and database ops | — |

## Development setup (macOS)

1. Command Line Tools: `xcode-select --install`
2. Homebrew (asks for your Mac password):
   `/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"`
   then follow its "Next steps" to add `brew` to your PATH.
3. Tools: `brew install node postgresql@17 && brew install --cask visual-studio-code`
4. Start PostgreSQL and create the databases:
   ```bash
   brew services start postgresql@17
   echo 'export PATH="/opt/homebrew/opt/postgresql@17/bin:$PATH"' >> ~/.zprofile
   createdb nakservis && createdb nakservis_test
   ```
5. PHP + Composer + Laravel installer: `/bin/bash -c "$(curl -fsSL https://php.new/install/mac/8.5)"`
6. Verify: `php -v && composer --version && laravel --version && psql --version`

## Run the API

```bash
cd apps/api
cp .env.example .env        # set DB_USERNAME to your macOS username
composer install
php artisan key:generate
php artisan migrate --seed          # seeds the service catalogue and all districts
php artisan nakservis:create-admin you@example.com "Your Name"
php artisan serve
php artisan schedule:work           # in another window: closes expired supplier invitations
```

Booking rules: [ADR 0004](docs/decisions/0004-booking-and-matching.md).

In development, phone login codes are written to `apps/api/storage/logs/laravel.log`
(search for `[OTP]`). API reference: [docs/api/v1.md](docs/api/v1.md).

Health check: `curl http://127.0.0.1:8000/api/health`
(returns HTTP 200 `"database": "connected"`, or HTTP 503 if PostgreSQL is down)

Tests: `php artisan test` (uses the `nakservis_test` database)

## Run the admin dashboard

With the API running on port 8000:

```bash
cd apps/admin
cp .env.example .env.local
npm install
npm run dev                 # http://localhost:3000
```

## Run the Customer app

Install Flutter once: `brew install --cask flutter`. With the API running on port 8000:

```bash
cd apps/customer
flutter pub get
flutter run -d web-server --web-port 5173    # http://127.0.0.1:5173
```

## Run the Supplier app

```bash
cd apps/supplier
flutter pub get
flutter run -d web-server --web-port 5174    # http://127.0.0.1:5174
```

## Rules
- Never commit `.env` or any secret.
- Every schema change is a migration.
- Every significant decision gets an ADR in `docs/decisions/`.
