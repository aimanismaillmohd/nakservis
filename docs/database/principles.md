# Database Principles

- UUID primary keys on every domain table.
- Foreign key constraints everywhere a relationship exists.
- Indexes on frequently queried fields (status, foreign keys, created_at).
- `created_at` / `updated_at` on every table.
- Financial records are append-only: corrections are new entries, never updates or deletes.
- Sensitive data has controlled access.
- All schema changes go through version-controlled migrations.

## Domains
| Domain | Tables |
|---|---|
| Identity | users, customer_profiles, supplier_profiles |
| Catalogue | service_categories, services, supplier_services |
| Booking | addresses, bookings, booking_invitations |
| Quotation | quotations, quotation_items |
| Transaction | payments, financial_entries, payouts |
| Operations | jobs, disputes, reviews, audit_logs |

Supporting tables (later): notifications, uploaded documents, device tokens, idempotency records.
