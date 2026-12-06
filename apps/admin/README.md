# NAKservis! Admin Dashboard

Next.js 16 web app for NAKservis administrators.

## What it does (Sprint 1)
- Admin sign-in (email + password). The API token is kept in an httpOnly cookie for 8 hours and never reaches browser JavaScript.
- **Overview**: live counts of pending suppliers, suppliers, customers and catalogue items.
- **Supplier verification**: filter by status, view an application, approve it, or reject it with a reason the supplier sees.
- **Service catalogue**: add categories and services; hide or show them (nothing is deleted).
- **Users**: filter and search; suspend (signs the user out everywhere) or reactivate.

All data comes from the Laravel API (`apps/api`). Every call is made from the Next.js server.

## Run it locally
1. Start the API: `cd apps/api && php artisan serve` (port 8000).
2. `cp .env.example .env.local` (points at `http://127.0.0.1:8000/api/v1`).
3. `npm install && npm run dev`, then open http://localhost:3000.
4. Sign in with an admin created by `php artisan nakservis:create-admin you@example.com "Your Name"` in `apps/api`.

Demo data for screenshots: `php artisan db:seed --class=DemoSeeder` in `apps/api` (refuses to run in production).

## Checks
`npx tsc --noEmit` · `npm run lint` · `npm run build`
