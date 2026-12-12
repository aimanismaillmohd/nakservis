# ADR 0010 — Bahasa Melayu and English in both apps and the API

- **Status:** Accepted (translations are a draft for native review)
- **Date:** 2026-12-12

## Context
Most customers and suppliers in Malaysia prefer Bahasa Melayu. The apps were English only, though the customer
profile already saved a language choice.

## Decisions
| Topic | Decision |
|---|---|
| Default | **Bahasa Melayu.** English is one tap away: a switch on each welcome screen before sign-in, the language field on the customer profile, and the supplier menu |
| Saved choice | Customers: `customer_profiles.preferred_language`. Suppliers: new `supplier_profiles.preferred_language` (default `ms`). A new user keeps the language they picked on the welcome screen |
| App text | English text stays in the code and goes through `tr('…', [args])` (`nakservis_core`); `{0}`, `{1}` are placeholders. Malay lives in one dictionary per package: `i18n_ms_core.dart`, `apps/customer/lib/i18n_ms.dart`, `apps/supplier/lib/i18n_ms.dart`. A missing Malay entry shows the English, never a blank |
| API answers | Each app sends `Accept-Language`; the API's `SetLocaleFromHeader` middleware answers error and validation messages in `ms` or `en` (`apps/api/lang/ms.json`, `lang/ms/validation.php`). Requests without the header (admin site, payment callbacks) stay English |
| Notices | Each in-app notice is written in the **recipient's** saved language when it is sent, so a customer and supplier on the same booking each read their own. Old notices keep the language they were written in |
| Not translated | Service, category and district names (they come from the catalogue, set by the admin); the admin site; the brand "NAKservis!"; language names ("Bahasa Melayu", "English"); the system date and time pickers, which follow the phone's language |
| Words | penyedia (supplier), tempahan (booking), sebut harga (quotation), kerja (job), daerah (district), pembayaran (payout) |
| Tests | Widget tests read English (`debugForceLanguage = 'en'`), and separate tests check the Malay screens; API tests check both languages and per-recipient notices |

## Open
- A native Malay speaker should review every dictionary before launch; the current text is a draft.
- Catalogue names in Malay would need a second name column per service and district.
