# Phase 1 — Project Re-Audit

Date: 2026-12-02. Baseline commit `4839548` (main = production-readiness).

## Baseline (measured before any change in this mission)
| Check | Result |
|---|---|
| `flutter analyze` | 0 issues |
| `flutter test --coverage` | **334 / 334 passed**, line coverage 71.7 % (10,538 / 14,705) |
| Release APK signer | `CN=Masrofy Upload Key, OU=Development, O=Masrofy, C=EG` (apksigner); not a debug key |
| Release manifest permissions | `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `USE_BIOMETRIC`, `USE_FINGERPRINT`, `VIBRATE`, app-private `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`; **no `INTERNET`** |

## Architecture (as found)
- Flutter 3.47 / Dart 3.13. Clean layers: `domain` (entities, pure use cases), `data` (Hive CE data sources, codecs, backup, import, receipts, demo), `presentation` (Cubits, screens, widgets), `core` (security, notifications, storage, diagnostics), `di` (get_it), `routing` (go_router `StatefulShellRoute`).
- Money is an `int` piaster extension type (`Money`). Every total goes through `balanceEffect` / `expenseEffect` / `incomeEffect`, so refunds and split parts are handled in one place.
- Storage: Hive boxes of JSON strings, AES-encrypted with a key in Keystore/Keychain, schema v5, ordered idempotent migrations with quarantine of malformed records.
- No network layer, no analytics, no crash reporting, no remote config. The app is offline and local only.

## Findings of this audit
| ID | Area | Finding | Severity | Status |
|---|---|---|---|---|
| A-1 | Performance | Hot paths built a new local `DateTime` per transaction (dashboard week, report/budget ranges, insights, calendar). On 10,000 transactions the dashboard summary took 8.9 s and the monthly report 2.1 s (Windows host). | P1 | **Fixed**: bounds computed once and compared directly. Now 9 ms and 28 ms (see Phase 6). |
| A-2 | Privacy | `image_picker` left plaintext receipt photos (camera original, resized copy, gallery copy) in the app cache. `file_picker` left copies of chosen backup/CSV files there. | P1 | **Fixed**: copies are deleted right after reading, and leftovers are swept at start (`deletePickerTemporaryFiles`, `clearTemporaryFiles`). Test added. |
| A-3 | Backup | No test proved that refunds, split parts, receipt links and weekly/custom budgets survive an encrypted backup round trip. | P2 | **Fixed**: test added and passing. |
| A-4 | Repo hygiene | `android/build/` (Gradle lint reports) was not ignored. | P3 | **Fixed** in `.gitignore`. |
| A-5 | Branding | Launcher label is `Masrofy`, documents say `Masroofy`, the in-app name is `مصروفي`, and the name is crowded in both stores. | P1 (business) | **Blocked**: the owner deferred the rename (shortlist recorded). |
| A-6 | UX | New empty split row shows "required" errors as soon as another field changes. | P3 | Open (documented). |
| A-7 | Build | `cryptography_flutter` and `file_picker` still apply the Kotlin Gradle Plugin; Flutter warns that a future version will refuse this. | P2 | Open: needs upstream releases (file_picker 13 is a major update, not taken blind). |
| A-8 | Build | `kotlin.incremental=false` (Windows cross-drive cache bug). Slower Kotlin compiles only. | P3 | Accepted. |
| A-9 | iOS | No macOS here, so iOS cannot be built or archived locally. | P1 for iOS release | **Blocked / UNVERIFIED**: CI or a Mac is needed. |

Detailed areas follow in their phase documents (financial: Phase 2, security: Phase 3, database: Phase 4, UI: Phase 5, performance: Phase 6, permissions: Phase 7, dependencies: Phase 8).
