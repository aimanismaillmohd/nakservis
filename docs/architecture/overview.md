# Architecture Overview

```
Customer App (Flutter) ─┐
Supplier App (Flutter) ─┼──► REST API (Laravel, modular monolith) ──► PostgreSQL
Admin Dashboard (Next) ─┘                     │
                                              └──► Queue (database → Redis later)
```

## Backend modules (planned)
| Module | Responsibility |
|---|---|
| Identity | Users, profiles, roles, OTP |
| Catalogue | Service categories, services, supplier services |
| Booking | Addresses, bookings, invitations, matching |
| Quotation | Quotations and line items |
| Transaction | Payments, ledger entries, payouts |
| Operations | Jobs, disputes, reviews, audit logs |

## Booking lifecycle
Draft → Submitted → Matching → Supplier Accepted → Quotation Pending →
Customer Approved → Payment Pending → Paid → In Progress → Work Submitted →
Completed → Payout Pending → Paid Out

Alternative outcomes: No Supplier Available, Cancelled, Expired, Disputed, Refunded.

## Payment lifecycle (separate from booking)
Created → Pending → Successful

Alternative outcomes: Failed, Expired, Refund Pending, Partially Refunded, Refunded.

## Critical transaction controls
1. Only approved quotations can initiate payment.
2. Payment success is verified with the payment provider.
3. Webhooks are idempotent.
4. Duplicate payouts are prevented.
5. Financial adjustments are auditable.
6. Refund and cancellation rules are explicit.
7. An open dispute blocks automatic payout.

> Escrow needs separate payment-provider and Malaysian legal validation.
