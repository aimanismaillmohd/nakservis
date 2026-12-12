# NAKservis! Customer app

Flutter app for customers. Sprint 1 screens:

| Screen | What it does |
|---|---|
| Welcome | What NAKservis! is; "Get started" |
| Phone | Malaysian mobile number, checked on the phone before sending |
| Code (OTP) | 6-digit SMS code, auto-submits, resend countdown |
| Profile | Name (required), email (optional), language (Bahasa Melayu / English). Shown right after sign-up, and editable later from Account |
| Language | Bahasa Melayu by default; switch to English on the welcome screen or in the profile. Notices follow the saved choice (ADR 0010) |
| Home | Greeting, search, category grid, "How NAKservis! works" |
| Category | The category's services |
| Services | All services, with search by name |
| Service details | Description and **Book this service** |
| Book a service | District (searchable, by state; districts not open yet show "Coming soon" and cannot be chosen), address, preferred date (tomorrow to 14 days ahead), note for the supplier |
| Booking details | Status (finding a supplier / confirmed / no supplier / cancelled), supplier name and phone once confirmed, cancel. Checks for a supplier every 20 seconds |
| Quotation | Lines and total from the supplier; **Pay** in the app by FPX online banking or Touch 'n Go eWallet (paying approves it), or **Decline** (with reason). No cash |
| Job done | Payment receipt (NAKservis! pays the supplier), then a 1–5 star rating with comment |
| My bookings | All bookings; open ones, finished ones not yet rated, and recent "no supplier" ones also show on Home |
| Book again | A booking with no supplier (**Try another date**) or a cancelled one (**Book again**) reopens the form with the same service, district, address and note; only the date is chosen again |
| Notifications | Bell on Home with an inbox: supplier found, quotation received, work started, job done, cancellations, refunds. Tapping one opens the booking |
| Help & support | Common questions (payment, cancelling, no supplier, suppliers, districts) and NAKservis! support by WhatsApp, phone or email once the owner sets them |
| Account | Profile summary, edit profile, help & support, sign out |

Shared code (API client, sign-in, theme, phone and code screens) lives in
[`packages/nakservis_core`](../../packages/nakservis_core) and is reused by the Supplier app.

## Run it

Start the API first (see the root README), then:

```bash
cd apps/customer
flutter pub get
flutter run -d web-server --web-port 5173     # open http://127.0.0.1:5173 in any browser
```

Sign in with any Malaysian mobile number; the code appears in
`apps/api/storage/logs/laravel.log` (search `[OTP]`).

Other devices need their own tools: iPhone simulator needs Xcode; Android emulator needs Android Studio
and the API address `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1`.

## Tests

```bash
flutter analyze && flutter test
(cd ../../packages/nakservis_core && flutter test)
```

`test/customer_flow_test.dart` walks sign-up → profile → home → category → service, a returning
customer's search, and the offline launch screen, against a fake API.

## Not in Sprint 1
- Real FPX / Touch 'n Go payments need a payment gateway account; until then a local **test payment page** opens. Push notifications to the phone while the app is closed (needs Firebase).
