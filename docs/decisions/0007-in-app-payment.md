# ADR 0007 — All payment in the app: FPX and Touch 'n Go only

- **Status:** Accepted (replaces the "Payment" row of ADR 0006)
- **Date:** 2026-12-12

## Context
ADR 0006 let customers pay suppliers directly. The owner decided: **all payment happens in the app, no cash,
Touch 'n Go eWallet and FPX online banking only.**

## Decisions
| Topic | Decision | Decided by |
|---|---|---|
| Methods | FPX online banking and Touch 'n Go eWallet only. Cash, cards and others are refused by the API | Owner |
| When | The customer pays a quotation in the app; **paying is what approves it**. The supplier can start only after it is paid | Assumption |
| Money flow | NAKservis! receives the payment, holds it until the job is done, then owes the supplier a **payout**: paid amount minus commission, by bank transfer within 3 working days | Assumption |
| Commission | **25 % to NAKservis!, 75 % to the supplier** (decided 2026-12-12). Setting `PLATFORM_COMMISSION_PERCENT`, default 25. The commission is rounded to the nearest sen; the supplier gets the rest. Suppliers see their 75 % share when writing a quotation | Owner |
| Supplier bank account | Required to submit for verification; account number stored encrypted and shown only as the last 4 digits, except to admins on the payouts page | Assumption |
| Cancelling | A paid booking cannot be cancelled by the customer in the app (they contact support). An admin cancel marks the payment **refund due**; the admin refunds in the provider's dashboard and records the reference | Assumption |
| Safety | Every provider notification is signature-checked and idempotent. Only one paid payment per booking (database rule). Money that arrives for a quotation that changed or a booking that was cancelled becomes a refund, never lost. Unfinished checkouts are given up after 30 minutes. While a customer is paying, the supplier cannot change the quotation | Assumption |
| Provider | Pluggable (`PaymentGateway`, selected by `PAYMENT_DRIVER`). Until the owner opens a merchant account, `PAYMENT_DRIVER=test` gives a **local test payment page** (pay or fail), refused in production | Assumption |

## To go live
1. Open a merchant account with a Malaysian payment gateway that offers **both FPX and Touch 'n Go eWallet** (confirm both with the provider).
2. Add a `PaymentGateway` class for it: create the checkout, and verify its callback signature.
3. Set `PAYMENT_DRIVER` and the provider's keys in the server's `.env` (never in git).
4. Point the provider's callback URL to `POST /api/v1/payments/callback/{provider}`.
