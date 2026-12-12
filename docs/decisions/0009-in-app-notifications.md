# ADR 0009 — In-app notifications now, phone push later

- **Status:** Accepted
- **Date:** 2026-12-12

## Context
Suppliers must answer invitations within 2 hours, and customers need to know when a quotation arrives. Push
notifications to phones need a Firebase project (and app store builds), which only the owner can set up.

## Decisions
| Topic | Decision |
|---|---|
| Inbox | Every user has an in-app inbox (Laravel database notifications). A bell with the unread count sits on the Customer home screen and the Supplier dashboard; it checks every 30 seconds while the app is open |
| Events | **Supplier:** new invitation, customer paid, booking cancelled, new review, payout sent, verified / not approved. **Customer:** supplier took the booking, no supplier available, quotation received, work started, job done, booking cancelled by NAKservis!, refund made. Nobody is told about their own action |
| Opening | Tapping a notice marks it read and opens its booking (supplier: invitations and verification news open the dashboard) |
| Consistency | Notices are written in the same database transaction as the change, so a notice never describes something that did not happen |
| Push later | `App\Notifications\AppNotice` is the single notice type: adding Firebase Cloud Messaging means adding one channel to its `via()` and saving device tokens. Needs the owner's Firebase project |
