# ADR 0006 — Quotations, job progress, payment and reviews (Sprint 3)

- **Status:** Accepted
- **Date:** 2026-12-12

## Context
After Sprint 2 a supplier could accept a booking, but nothing happened afterwards. The owner asked for the apps to
be made usable end to end, in auto mode, and has not yet chosen a payment provider or a commission rate.

## Decisions (all assumptions, made in auto mode; easy to change)
| Topic | Decision |
|---|---|
| Steps | `accepted` → supplier sends an itemised **quotation** → customer **approves** or **declines** (with optional reason) → supplier taps **Start job** (`in_progress`) → **Mark job as done** (`completed`) → customer **rates** 1–5 stars with an optional comment |
| Quotations | Lines of description × quantity × price each, in sen (RM 1 = 100 sen) so there are no rounding errors. Up to 20 lines, RM 50,000 total, 5 quotations per booking. A new quotation replaces one not yet answered. After a decline the supplier can send a revised one. None after approval |
| Starting | Only with an approved quotation. No date check: supplier and customer may agree another day by phone |
| Cancelling | Customers can cancel until work starts. After that only an admin can (disputes); a pending quotation is withdrawn on cancel |
| Payment | **No online payment yet.** The customer pays the approved total directly to the supplier (cash or bank transfer); the app records it as `final_amount_sen` when the job is done. **No commission** is collected until a payment provider is chosen |
| Reviews | One per completed booking, by its customer. The supplier sees their average and count; admins see it on the supplier page. Not used in matching yet |
| Updates | No push notifications yet: the customer's booking screen checks every 20 seconds and the supplier's job screen every 30 seconds while open |

## Needs the owner
- Payment provider (e.g. an FPX gateway), commission rate and payout timing: then payment moves into the app.
- Whether ratings should influence matching order.
