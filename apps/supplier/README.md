# NAKservis! Supplier app (Partner)

Flutter app for suppliers. Sprint 1 covers signing up and getting verified:

| Screen | What it does |
|---|---|
| Welcome | Who the app is for and the three steps to get verified |
| Phone and code | Same sign-in as the Customer app (shared from `packages/nakservis_core`), with role `supplier` |
| Dashboard | Verification status (not yet submitted / under review / verified / not approved with reason / suspended), set-up checklist, **Submit for verification** |
| Business details | Individual or company, business name, SSM number (company), contact person, service area, about. Name, type and SSM number lock while under review or verified |
| Services you offer | Catalogue grouped by category, tick the services (up to 50) |
| Areas you cover | Every district in Malaysia, grouped by state (fold open a state; states with open districts first), "Select all" per state. "Coming soon" districts can be chosen but get no bookings until NAKservis! opens them. Required to submit |
| Invitations (dashboard, once verified) | Bookings offered to you, with time left (2 hours each). Open one to see the job and your hours that day, then **Accept and choose visit time** or **Decline** |
| Jobs | Open jobs with address and customer name and phone. **Write quotation** (lines × quantity × price, note), revise it, **Start job** once the customer has paid in the app, **Mark job as done**; then your payout and the customer's rating. Past jobs list |
| Rating | Average stars and review count on the dashboard |
| Bank account for payouts | Required to submit. Customers pay in the app; NAKservis! transfers your earnings (75 % of what the customer paid; 25 % is commission) within 3 working days of the job being done. Each finished job shows the payout and when it was paid |
| Earnings | Paid to your bank, still to be paid, this month so far, and every payout (customer paid, commission, your share, due date or bank reference) |
| Notifications | Bell on the dashboard with an inbox: invitations, payments, cancellations, reviews, payouts, verification |
| Help & support | From the menu: common questions (invitations, payment, commission, no cash, quotations, cancellations) and NAKservis! support contact |
| Language | Bahasa Melayu by default; switch to English on the welcome screen or from the menu. The choice is saved, and notices follow it (ADR 0010) |
| Weekly working hours | Time ranges per day, Monday first; "Copy Monday's hours to Tue–Fri"; overlaps and end-before-start are flagged before saving |

Submitting needs business details (including team size: how many workers you have), at least one service, at least one area and a bank account. Working hours are optional to submit, but you are only offered bookings on days you work.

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
- Push notifications to the phone while the app is closed (need Firebase). The in-app bell shows new invitations while the app is open.
