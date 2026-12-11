# ADR 0004 — Booking and supplier matching (Sprint 2)

- **Status:** Accepted
- **Date:** 2026-12-11

## Decisions
| Area | Decision | Decided by |
|---|---|---|
| Location | A fixed **area list** (state › area). Customers pick one area per booking; suppliers tick the areas they cover. Admins add and hide areas. Starts with 25 Klang Valley areas. **Replaced by ADR 0005:** every district in Malaysia, opened one by one | Owner |
| Inviting suppliers | **One at a time.** If the supplier declines or lets it expire, the next matching supplier is invited | Owner |
| Invitation time | **2 hours**, but never past midnight at the start of the preferred day | Owner (cap: assumption) |
| Visit time | Customer picks a **date only** (tomorrow up to 14 days ahead). The supplier proposes the time when accepting, inside their working hours that day | Owner |
| Who is matched | Approved, active suppliers who offer the service, cover the area, have working hours on that weekday, and were not invited to this booking before | Assumption |
| Order | Fewest invitations in the last 30 days first, then longest-verified | Assumption (spreads work fairly) |
| Giving up | After **5** suppliers, or when none match, the booking becomes `no_supplier` and shows on the admin overview | Assumption |
| Limits | 3 bookings waiting for a supplier per customer; 10 new bookings per customer per hour | Assumption (abuse control) |
| Privacy | Before accepting, the supplier sees service, area, date and the customer's note, not the address. After accepting, the customer and supplier see each other's name and phone, and the supplier sees the address. Hidden again if the booking is cancelled | Assumption — **check with the PDPA review** |
| Cancelling | Customer can cancel while `matching` or `accepted` (no payment exists yet). Admin can cancel with a reason the customer sees | Assumption |
| Service area text | The supplier's free-text service area is now optional "coverage notes"; submission requires at least one area instead | Follows from the area list |

All numbers are settings in `apps/api/config/booking.php` (and `.env`).

## Consequences
- Suppliers are not notified outside the app yet (no SMS or push provider). With 2-hour invitations they must open the app regularly; the dashboard refreshes every 30 seconds while open. Push notifications are the next important gap.
- Approved suppliers from Sprint 1 receive nothing until they choose areas; the Supplier app and admin page say so.
- Quotations, payment, job progress and reviews are not part of this sprint.
