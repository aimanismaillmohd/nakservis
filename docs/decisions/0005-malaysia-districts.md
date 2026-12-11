# ADR 0005 — Areas cover every district in Malaysia, opened one by one

- **Status:** Accepted (changes the "Location" row of ADR 0004)
- **Date:** 2026-12-12

## Context
Sprint 2 started with 25 hand-picked Klang Valley areas. The owner asked for the whole of Malaysia, grouped by
state and district, with each area either open or not yet open, a "coming soon" message for customers in areas
that are not open, and admins opening areas from the Areas page.

## Decisions
| Topic | Decision | Decided by |
|---|---|---|
| Level of detail | **Districts only** (state › district). No smaller areas inside districts | Owner |
| List | 161 entries: every district of the 13 states, plus Kuala Lumpur, Putrajaya, Labuan and Perlis as one entry each (they have no districts) | Assumption: check the Sabah and Sarawak lists against current gazettes |
| Open status | New `is_open`, separate from `is_active` (hidden). Open = customers can book. Not open = shown as "Coming soon" | Owner |
| Open at launch | Kuala Lumpur, Putrajaya and the Selangor districts Petaling, Hulu Langat, Klang, Gombak and Sepang (where the Sprint 2 areas were) | Assumption |
| Customers | Unopened districts appear in the picker with "Coming soon" and cannot be chosen; the API refuses them too (422 on `area_id`). States with an open district are listed first | Owner (message), assumption (ordering) |
| Suppliers | May choose districts that are not open yet; they get no invitations there until it opens. The app warns a verified supplier whose districts are all closed | Assumption (shows admins where suppliers are ready) |
| Admin | Areas page groups districts by state, with **Open / Close**, approved suppliers per district, and an overview count. Opening and closing are audited (`area.opened`, `area.closed`). Closing stops new bookings only; bookings already made carry on | Owner (open from Areas page), assumption (rest) |
| Wording | The apps are in English for now, so the message reads "Coming soon"; it becomes "Akan datang" when the Bahasa Melayu text is added | Assumption |

## Upgrade
`php artisan migrate` converts a database that already has the Sprint 2 areas. It does three things:
- moves suppliers' choices and bookings to the matching district;
- removes the old areas;
- opens the launch districts.

A new database gets the districts from `migrate --seed`. Running `AreaSeeder` again never changes whether a district is open.
