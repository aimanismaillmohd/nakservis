# ADR 0002 — Identity and Service Catalogue

- **Status:** Accepted
- **Date:** 2026-12-05

## Decisions
| Area | Decision | Reason |
|---|---|---|
| Customer & supplier login | Malaysian mobile number + 6-digit SMS code (OTP), no password | Familiar for Malaysian users; no password resets |
| Admin login | Email + password; admins created only with `php artisan nakservis:create-admin` | No self-registration, no seeded default passwords |
| API tokens | Laravel Sanctum bearer tokens, one per device; logout revokes that device only | Works for Flutter apps and the Next.js dashboard |
| Roles | One role per account: `customer`, `supplier`, `admin` | Simple access rules; a person who is both uses two numbers for now |
| Phone format | Stored as E.164 (`+60…`) | One canonical form for lookups and SMS providers |
| SMS provider | Not chosen. `OTP_DRIVER=log` writes codes to the log in development and refuses to run in production | Lets Sprint 1 proceed; choosing a provider is a business decision |
| Supplier verification | `draft → pending → approved / rejected`; business name, type and SSM number lock once submitted | Admins verify what they approved |
| Catalogue changes | Categories and services are deactivated, never deleted | Future bookings keep valid references |
| Audit | Submissions, approvals, rejections, suspensions and catalogue edits write to append-only `audit_logs` | Traceability |

## OTP controls
- Code valid 5 minutes, single use, 5 wrong attempts locks it.
- 60-second resend cooldown; 10 requests per phone per hour and 10 per IP per minute.
- Only an HMAC-SHA256 hash of the code is stored.
- The request endpoint answers the same whether or not the number is registered.

## Open questions
- Which SMS provider (and its cost per message).
- Whether one person may hold both a customer and a supplier account on one number.
- Verification documents (MyKad, SSM certificate) need file uploads and a PDPA review before they are collected.
