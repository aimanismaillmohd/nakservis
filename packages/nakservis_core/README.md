# nakservis_core

Shared Flutter code for the NAKservis! Customer and Supplier apps. Used as a local path dependency.

| File | What |
|---|---|
| `lib/src/api/api_client.dart` | JSON client for `/api/v1`, bearer token, `ApiException` (field errors, `retry_after`) |
| `lib/src/api/models.dart` | `AppUser`, `CustomerProfile`, `SupplierProfile` (+ `VerificationStatus`, `AvailabilitySlot`), `ServiceCategory`, `Service`, `OtpRequestResult` |
| `lib/src/api/catalogue_api.dart` | Public catalogue calls |
| `lib/src/auth/session.dart` | Sign-in state: restore saved token, OTP request/verify, sign out, expire on 401 |
| `lib/src/auth/token_store.dart` | Secure token storage (Keychain / Keystore) |
| `lib/src/phone.dart` | Malaysian mobile number rules, same as the API |
| `lib/src/ui/` | Theme, `SessionScope`, shared widgets, phone and code (OTP) screens |

Tests: `flutter test`. Decisions: [ADR 0003](../../docs/decisions/0003-mobile-apps.md).
