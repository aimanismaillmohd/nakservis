# NAKservis! Supplier app (Partner)

Flutter app for suppliers. Sprint 1 covers signing up and getting verified:

| Screen | What it does |
|---|---|
| Welcome | Who the app is for and the three steps to get verified |
| Phone and code | Same sign-in as the Customer app (shared from `packages/nakservis_core`), with role `supplier` |
| Dashboard | Verification status (not yet submitted / under review / verified / not approved with reason / suspended), set-up checklist, **Submit for verification** |
| Business details | Individual or company, business name, SSM number (company), contact person, service area, about. Name, type and SSM number lock while under review or verified |
| Services you offer | Catalogue grouped by category, tick the services (up to 50) |
| Weekly working hours | Time ranges per day, Monday first; "Copy Monday's hours to Tue–Fri"; overlaps and end-before-start are flagged before saving |

Submitting needs business details and at least one service; working hours are recommended but optional (same rule as the API).

## Run it

Start the API first (see the root README), then:

```bash
cd apps/supplier
flutter pub get
flutter run -d web-server --web-port 5174     # open http://127.0.0.1:5174
```

Use a different number from any customer account (one role per number). The code appears in
`apps/api/storage/logs/laravel.log` (search `[OTP]`). Approve or reject the submission in the admin dashboard.

## Tests

```bash
flutter analyze && flutter test
```

`test/supplier_flow_test.dart` walks sign-up → business details → services → hours → submit → locked
identity fields, a rejected supplier re-submitting, and the hours overlap rules, against a fake API.

## Not in Sprint 1
- Verification documents (MyKad, SSM certificate): waiting on the PDPA review.
- Job invitations, quotations, jobs and earnings (Sprint 2 onwards).
