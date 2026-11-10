# Masrofy — Production-Readiness Audit

- **Date:** 2026-11-10
- **Branch audited:** `production-readiness` (= `docs/remove-outdated-project-reports` + `origin/main` @ `93fb9ba`)
- **Toolchain used:** Flutter 3.47.9 (stable), Dart 3.13.7, Windows 11

## 0. Baseline results

| Check | Result |
|---|---|
| `flutter pub get` | OK — 54 packages have newer versions outside constraints |
| `flutter analyze` | **No issues** (with `flutter_lints` + `strict-casts/inference/raw-types`) |
| `flutter test --coverage` | **119 / 119 passed** (≈ 90 s) |
| Line coverage (lib, incl. generated l10n) | **69.2 %** — domain 78.4 %, cubits 79.5 %, data 82.1 %, core 70.0 %, UI 67.9 % |
| CI (`.github/workflows/flutter-quality.yml`) | Green on `main`; runs analyze + test only, on **Flutter beta 3.42.0-0.4.pre** |

`flutter pub outdated` (direct deps with newer *major* versions):

| Package | Current | Latest | Note |
|---|---|---|---|
| go_router | 17.5.0 | 18.1.4 | major |
| file_picker | 10.3.7 (exact pin) | 13.3.3 | major, exact pin blocks patches |
| flutter_secure_storage | 10.3.4 | 11.2.0 | major |
| equatable | 2.1.0 | 3.0.0 | major |
| cupertino_icons | 1.0.9 | 2.0.0 | major (icons not used — see §1.1) |
| freezed (dev) | 3.2.5 | 4.0.3 | major |
| mockito (dev) | 5.6.4 | 5.8.1 | minor |
| hive / hive_flutter | 2.2.3 / 1.1.0 | — | **unmaintained since 2022** |

---

## 1.1 Project map

### Stack

| Concern | Choice |
|---|---|
| App type | **Offline-only, local-first** personal finance tracker. No backend, no network calls, no accounts. |
| Platforms | Android + iOS are the release targets. `web/`, `windows/`, `macos/`, `linux/` folders exist (web has a dedicated export writer). |
| Languages | Arabic (default, RTL) + English — `flutter_localizations` + ARB (`lib/l10n/app_ar.arb` is the template). |
| State | `flutter_bloc` 9 (Cubits only). |
| DI | `get_it` 9 (`lib/di/service_locator.dart`) — global service locator. |
| Navigation | `go_router` 17 — `StatefulShellRoute.indexedStack` with 5 tabs + 3 pushed routes. |
| Storage | `hive` 2 with **AES-encrypted boxes** (key in `flutter_secure_storage`), JSON-string records, versioned migrations (schema v3), quarantine store for corrupt records. |
| Security | PIN app lock (salted iterated SHA-256, lockout), optional biometrics (`local_auth` 3), financial-amount masking. |
| Export | Excel (`excel`), PDF (`pdf` + `printing`), JSON backup/restore (`file_picker`). |
| Charts | `fl_chart`. |
| Codegen | `freezed` + `json_serializable` (only `Category`, `CategoryModel`, `CategoriesState`). Generated files are committed. |

### Architecture (Clean-ish layers)

```
lib/
  app/            MaterialApp + async bootstrap (FutureBuilder) + retry
  core/           security, storage (Hive bootstrap, encryption, migrations), settings, theme, export naming
  data/           Hive/in-memory data sources, models (JSON), repository impls, backup, export
  domain/         entities, repository interfaces, use cases (validation + calculations)
  presentation/   cubits, screens, widgets, shell, app-lock gate
  routing/        go_router configuration
  di/             get_it registrations
```

### Features

| Feature | Screens | State | Use cases / services | Data |
|---|---|---|---|---|
| Transactions | Dashboard, History, `AddTransactionSheet` | `TransactionsCubit` (app-wide) | Watch/Save/DeleteTransaction | `HiveTransactionLocalDataSource` (`transactions_v2`) |
| Categories | Settings → Categories | `CategoriesCubit` | Watch/SaveCustom/SetVisibility/SetDefaultWallet/InitializeDefaults | `categories_v2` |
| Wallet balances | Settings → Wallet balances | `WalletBalancesCubit` | SetWalletCurrentBalance + calculator | `wallet_balances_v2` |
| Budgets | Budgets tab | `BudgetsCubit` | Watch/GetForMonth/Save/Delete/CalculateProgress | `budgets_v1` |
| Reports | Reports tab | `ReportsCubit` | BuildReport | (derived from transactions) |
| Settings | Settings tab | `AppSettingsCubit` (singleton) | `AppSettingsStore` | `settings_v2` |
| App lock | `AppLockGate`, settings dialogs | `AppLockCubit` | `AppLockService`, `BiometricAuthenticationService` | `flutter_secure_storage` |
| Backup / export | Settings, Reports | — (called from widgets) | `BackupRestoreService`, `DataExportService` | all boxes |
| Onboarding | `OnboardingScreen` | `AppSettingsCubit` | — | `settings_v2` |

### Navigation map

| Route | Screen | Notes |
|---|---|---|
| `/dashboard` (initial) | DashboardScreen | shell branch 0 |
| `/history` | HistoryScreen | shell branch 1 |
| `/reports` | ReportsScreen (+ `ReportsCubit`) | shell branch 2 |
| `/budgets` | BudgetsScreen (+ `BudgetsCubit`) | shell branch 3 |
| `/settings` | SettingsScreen | shell branch 4 |
| `/settings/categories` | CategoriesScreen | pushed, outside shell |
| `/settings/wallet-balances` | WalletBalancesScreen | pushed |
| `/settings/onboarding` | OnboardingScreen (preview) | pushed |
| any other | NotFoundScreen | `errorBuilder` |

Guards: onboarding and app lock are **not** router redirects; they wrap the router output in `MaterialApp.router.builder`
(`OnboardingScreen` when not onboarded, otherwise `AppLockGate`). No deep links are declared on Android/iOS.

### Data flow

```mermaid
flowchart LR
  W[Widgets / Screens] -->|events| C[Cubits]
  W -.->|direct calls: export, backup, delete-all| S[BackupRestoreService / DataExportService]
  C --> U[Use cases]
  U --> R[Repository interfaces]
  R --> RI[Repository impls]
  RI --> DS[Local data sources]
  DS --> H[(Hive boxes - AES)]
  S --> DS
  H -. box.watch .-> DS -. Stream .-> RI -. Stream .-> C -. state .-> W
  K[(Keychain / Keystore)] --> H
  AL[AppLockService] --> K
```

### Dependency usage check

All direct dependencies are imported somewhere in `lib/`. `cupertino_icons` isn't imported directly, but it **must stay**: framework widgets compile `CupertinoIcons` glyphs into the app (confirmed by the release build's icon tree-shaker). A removal attempted in Phase 2 was reverted.
`crypto` is used by the PIN hasher and quarantine store. `uuid` for IDs. `flutter_web_plugins` for `usePathUrlStrategy`.

---

## 1.2 Bugs & correctness

| # | Finding | Evidence | Status |
|---|---|---|---|
| B1 | **Money is `double` end-to-end.** Sums of many fractional amounts drift (`0.1 + 0.2 != 0.3`); budget "exceeded" thresholds and wallet balances compare drifted values. | `FinancialTransaction.amount`, `Budget.amount`, `WalletBalance.baseBalance`, all calculators (86 `double` uses) | Confirmed |
| B2 | **Editing a transaction rounds its amount.** The edit form pre-fills `amount.toStringAsFixed(0)`, so saving an edited `12.50` stores `13`. | `add_transaction_sheet.dart:50` | Confirmed |
| B3 | **Amount parsing is wrong for the target market.** `,` is replaced by `.`, so `1,500` is saved as `1.5`; Arabic-Indic digits (`١٢٣`) and the Arabic decimal separator (`٫`) are rejected; `NaN`/`Infinity` pass the `<= 0` check (and then fail in `jsonEncode`). No upper bound. | `add_transaction_sheet.dart:428`, budgets/wallet dialogs, `save_transaction.dart:62` | Confirmed |
| B4 | **Amounts are displayed with 0 decimals.** `formatMoney` uses `decimalDigits: 0`, so `12.50` shows as `13`, and totals look wrong. | `transaction_formatters.dart:20` | Confirmed |
| B5 | **Hardcoded Arabic error strings** emitted by `TransactionsCubit` and `WalletBalancesCubit` are shown verbatim in English mode (`_ => error`). | `transactions_cubit.dart:45,57,77,88`, `wallet_balances_cubit.dart:80,109`, `wallet_balances_screen.dart:29` | Confirmed |
| B6 | **App-lock load failure leaves the app stuck** on a lock icon forever (no try/catch in `AppLockCubit.load`; `unlock` exceptions leave `verifying`). | `app_lock_cubit.dart:23,147` | Confirmed by reading |
| B7 | **Date picker `firstDate: 2020`.** Editing a transaction dated before 2020 (possible via backup restore) trips the `initialDate >= firstDate` assertion (debug) / clamps (release). | `add_transaction_sheet.dart:316` | Confirmed by reading |
| B8 | **Backup restore accepts backups from a newer schema version** (`schemaVersion` is only checked `>= 1`). A future app's backup could be partially understood and silently lose fields. | `backup_restore_service.dart:186` | Confirmed |
| B9 | **Same-day ordering is unstable.** Sorting uses only `date`; picker dates are midnight, so same-day entries order arbitrarily. | `transaction_repository_impl.dart:39` | Confirmed |
| B10 | **Week starts on Monday** (`weekday - 1`). In Egypt the week conventionally starts on Saturday. Product decision — see DECISIONS D-011. | `build_dashboard_summary.dart`, `transaction_formatters.dart` | Suspected (product) |
| B11 | Release `ErrorWidget.builder` is hard-coded white (ignores dark theme). | `main.dart:28` | Confirmed |
| B12 | **Daylight-saving errors in date arithmetic** (found in Phase 5). `dayCount` used `difference().inDays`, and ranges/trend points stepped with `Duration(days: n)`. In a month with Egypt's spring-forward change (e.g. April 2026, where midnight on the 24th doesn't exist), the month counted 29 days, the daily average was wrong, and trend points after the change no longer matched day keys (they showed zero). Reproduced by a test that fails on the old code in the Africa/Cairo zone. | `report_filter.dart`, `build_report.dart`, `build_dashboard_summary.dart`, `transaction_filter.dart` | Confirmed, fixed |
| — | `BuildContext` across async gaps: all handlers check `context.mounted`/`mounted` after awaits. Streams/timers are cancelled in `close()`. Double-submit on the transaction form is prevented by `isSaving`. | — | Verified OK |
| — | Auth/session, token refresh, network errors, deep links | N/A — no backend, no network, no deep links | N/A |

## 1.3 Security (OWASP MASVS v2)

| # | MASVS | Finding | Severity |
|---|---|---|---|
| S1 | STORAGE-1 / RESILIENCE | **Android Auto Backup is enabled by default** (no `android:allowBackup`). The encrypted Hive files are backed up, but the AES key lives in Keystore-bound secure storage that is **not** restorable. After a device restore/migration the app finds encrypted data without a key and **fails to start forever** (only "Retry" is offered). The same lock-out happens on iOS after an unencrypted backup restore. | **Critical** |
| S2 | PLATFORM-3 | **No app-switcher privacy cover / `FLAG_SECURE`.** Balances and transactions are visible in the recent-apps thumbnail even when app lock is enabled. | High |
| S3 | AUTH-2 | **PIN entry breaks with Arabic-Indic digits** (`\d` only matches ASCII), so a user with an Arabic keyboard can't set or enter a PIN (or worse, sets one they can't reproduce on a different keyboard). | High |
| S4 | AUTH-2 | Lockout is a flat 5 min after every 5 failures, with no escalation; a 4-digit PIN can be brute-forced in ≈ 7 days of automated tapping. Lockout uses the wall clock (can be bypassed by changing the device time). | Medium |
| S5 | STORAGE-2 | **Backups are plaintext JSON** containing all financial records, and users aren't warned. | Medium |
| S6 | CODE-4 | Release build hardening is not scripted: no `--obfuscate --split-debug-info` documented/automated. R8 is on by default in Flutter release builds. `debuggable` is false in release by default. | Medium |
| S7 | PLATFORM-1 | Permissions: only `USE_BIOMETRIC` (Android) and `NSFaceIDUsageDescription` (iOS). Correct and minimal. `MainActivity` is exported (required for the launcher). | OK |
| S8 | NETWORK | No network usage → no cleartext or pinning concerns. Android `INTERNET` permission is only in debug/profile manifests. | OK |
| S9 | STORAGE-1 | Hive boxes AES-256 encrypted, key in Keystore/Keychain via `flutter_secure_storage`; corrupt records are quarantined as **hashes only** (no PII). | OK (good) |
| S10 | CRYPTO-1 | PIN hash: salted, 12 000 SHA-256 iterations, stored in secure storage. Comparison isn't constant-time (local-only threat, negligible). | Low |
| S11 | Secrets | No secrets in the repo or git history (checked `key.properties`, `*.jks`, `*.keystore`, `.env`, `google-services*`). `android/key.properties` exists locally and is git-ignored; the keystore lives outside the repo. | OK |
| S12 | Supply chain | `hive` 2.x is unmaintained (last release 2022). No known CVEs. | Medium |
| — | Backend authorization / App Check / rules | N/A — no backend. | N/A |

## 1.4 Performance

| # | Finding | Severity |
|---|---|---|
| P1 | `groupTransactionsByDay` calls `formatDay` (which builds a new `DateFormat`) **for every transaction on every rebuild** of History; `formatMoney` builds a `NumberFormat` per call (every list tile). Rebuilds happen on each filter/search change. | Medium |
| P2 | Every Hive box change re-decodes **all** JSON records on the main isolate, and three cubits (Transactions, Budgets, Reports) each subscribe independently → 3× full decode per write. Fine for hundreds of records; noticeable at many thousands. | Medium |
| P3 | Lists use slivers (`SliverList.separated`) — lazy. A few nested `shrinkWrap` lists in dialogs/cards (small, bounded). | OK |
| P4 | Startup: Hive init + migrations + DI run behind a loading screen (not before `runApp`). Good. | OK |
| P5 | Images: brand PNGs only, no network images. Fonts: Noto Sans + Noto Sans Arabic (4 TTFs) bundled. | OK |
| P6 | Profile-mode metrics (cold start, frame times) **can't be measured in this environment** (no device attached) — see Phase 4 notes. | — |

## 1.5 UI/UX

| # | Finding | Severity |
|---|---|---|
| U1 | **Exports and backups are written to the app's private documents directory**, and the snackbar shows a path the user can't open on Android/iOS. Backups are deleted on uninstall, so the backup feature gives false safety. | High |
| U2 | Long-running export/restore actions show no progress indicator and can be triggered twice. | Medium |
| U3 | Central theme exists (`AppTheme`, `AppSpacing`, `AppRadii`, `AppDurations`, `MasrofyThemeExtension`), and dark mode is supported. Only 2 raw `Colors.*` uses outside the theme. | OK (good) |
| U4 | Loading skeleton / empty / error states exist for main screens (`LoadingSkeleton`, `EmptyState`, category status views). The startup failure screen uses a `cloud_off` icon (misleading for an offline app) and has no recovery path for S1. | Low |
| U5 | Localization complete via ARB except B5. RTL handled via `EdgeInsetsDirectional`; amount fields forced LTR (correct for digits). | OK |
| U6 | Excel export headers are English-only, and the `Type`/`Wallet` columns contain enum names. | Low |
| U7 | Offline banner: N/A (offline-only app). | N/A |

## 1.6 Architecture & code quality

| # | Finding | Severity |
|---|---|---|
| A1 | Error model is inconsistent: Budgets/Categories cubits use typed failure enums, Transactions/Wallets cubits use raw strings, and services throw ad-hoc exceptions. | Medium |
| A2 | Widgets call `serviceLocator<…>()` directly for backup/export/report building (`settings_screen.dart`, `reports_screen.dart`, `dashboard_screen.dart`), bypassing cubits. Works, but it's harder to test and duplicates error handling. | Medium |
| A3 | Lint set is `flutter_lints` + strict language modes. Missing high-value rules: `unawaited_futures`, `cancel_subscriptions`, `close_sinks`, `always_declare_return_types`, `prefer_final_locals`, `avoid_dynamic_calls`, `only_throw_errors`, `unnecessary_await_in_return`, `use_build_context_synchronously` (already in core). | Medium |
| A4 | No error logging: release `FlutterError.onError` is a no-op, `PlatformDispatcher.onError` swallows, and every `catch (Object)` discards the error. Field failures are undiagnosable. | Medium |
| A5 | Good: domain is pure Dart, use cases are injectable with clocks/ID generators, repositories are behind interfaces, and in-memory fakes exist for every data source. | — |

## 1.7 Repository & DevOps

| # | Finding | Severity |
|---|---|---|
| R1 | `pubspec.yaml` SDK constraint `^3.12.0-113.2.beta` and CI pinned to **beta** `3.42.0-0.4.pre`, while `pubspec.lock` requires Flutter ≥ 3.44 — fragile and not a production channel. | High |
| R2 | CI has no format check, no `--fatal-infos`, no coverage, no Android/iOS build. Runs only on `main` PRs/pushes. | Medium |
| R3 | `applicationId`/`namespace`/iOS bundle ID are still **`com.example.masrofy`** — Google Play rejects the `com.example` prefix. | **Critical** (release blocker) |
| R4 | iOS: no `PrivacyInfo.xcprivacy`; no `CFBundleLocalizations` (system UI strings stay English for Arabic users). | Medium |
| R5 | `.gitignore` is complete for build/IDE/signing artifacts. `masrofy.iml` and `.idea/` are ignored. `coverage/` is ignored. | OK |
| R6 | Desktop/web platform folders aren't release targets. Kept (no cost, they're used for local previews), but excluded from release CI. | Low |
| R7 | README is accurate for features; it lacks release/flavor/obfuscation steps. | Low |

---

## 1.8 Prioritized issue table

| ID | Area | Severity | File(s) & line(s) | Problem | Impact | Proposed fix | Effort |
|---|---|---|---|---|---|---|---|
| C-1 | Security / data | Critical | `android/app/src/main/AndroidManifest.xml`; `core/storage/local_storage_bootstrap.dart`; `presentation/screens/startup/startup_failure_screen.dart` | Auto Backup restores encrypted data without its key (S1) | App permanently fails to start after device restore | `allowBackup=false` + `dataExtractionRules`/`fullBackupContent` exclusions; typed startup failure + "reset local data" recovery when the key is missing | M |
| C-2 | Release | Critical | `android/app/build.gradle.kts:38,50`; `ios/Runner.xcodeproj/project.pbxproj` | `com.example.masrofy` IDs (R3) | Play Store rejects the upload | Move to a real reverse-domain ID (D-004); move `MainActivity` package | S |
| H-1 | Correctness | High | `domain/entities/*`, `data/models/*`, calculators | Money as `double` (B1) | Rounding drift in totals/budgets/balances | Introduce integer minor units (`Money`, piasters); schema v4 migration; backup format v2 (reads v1) | L |
| H-2 | Correctness | High | `add_transaction_sheet.dart:50` | Edit rounds the amount (B2) | Silent data corruption on edit | Format the input with the exact minor units | S |
| H-3 | Correctness | High | `add_transaction_sheet.dart:428` + budget/wallet inputs | Wrong parsing of `,`, Arabic digits, NaN/∞ (B3) | Wrong amounts saved; Arabic users blocked | Shared `AmountParser` (normalize digits/separators, strict format, bounds) | S |
| H-4 | Security | High | `app_lock_service.dart:292`, PIN fields | Arabic-Indic digits in PIN (S3) | Users can't set/enter a PIN | Normalize digits before validate/hash; restrict input to digits | S |
| H-5 | Security | High | `app_lock_gate.dart`, `MainActivity.kt` | No privacy cover in the app switcher (S2) | Financial data leaks via the recents screenshot | Privacy overlay on `inactive/hidden/paused` + Android `FLAG_SECURE` when app lock is enabled | M |
| H-6 | UX / data | High | `data/export/local_export_writer_io.dart`; settings & reports screens | Exports go to an inaccessible private dir (U1) | Backups are unreachable and lost on uninstall | System "save as" dialog (`FilePicker.saveFile`) with a fallback to the share sheet; show the file name, not an internal path | M |
| H-7 | DevOps | High | `pubspec.yaml:22`; CI workflow | Beta SDK / beta CI (R1) | Non-reproducible, unsupported channel | Stable SDK constraint `^3.13.0`, CI on pinned stable 3.47.9 | S |
| M-1 | Correctness | Medium | `transaction_formatters.dart:20` | Display rounds to 0 decimals (B4) | Misleading amounts | Show 2 decimals only when fractional | S |
| M-2 | i18n / arch | Medium | `transactions_cubit.dart`, `wallet_balances_cubit.dart` | Hardcoded Arabic errors (B5, A1) | English users see Arabic errors | Typed failure enums mapped to l10n in the UI | S |
| M-3 | Correctness | Medium | `app_lock_cubit.dart` | Lock load/unlock failure stuck (B6) | App unusable until restart | try/catch → `failure` view state with retry (fail-closed) | S |
| M-4 | Security | Medium | `app_lock_service.dart` | Flat lockout, wall-clock (S4) | Slow brute force feasible | Escalating lockout (5→1 m, 10→5 m, 15→30 m, 20+→60 m); reject clock rollback | S |
| M-5 | Correctness | Medium | `backup_restore_service.dart:186` | Newer-schema backups accepted (B8) | Silent data loss | Reject `schemaVersion > current` with a specific message | S |
| M-6 | Security / UX | Medium | settings backup flow | Plaintext backups, no warning (S5) | Shared backups expose data | Warn before export; password-encrypted backups tracked as a follow-up (D-009) | S |
| M-7 | Observability | Medium | `main.dart`, all `catch (Object)` | Errors swallowed (A4) | Undiagnosable field issues | Local, PII-free, in-memory + file ring-buffer `AppLogger`; user-initiated "export diagnostics" (no third-party SDK — D-003) | M |
| M-8 | Performance | Medium | `transaction_day_group.dart`, `transaction_formatters.dart` | Formatter allocation per item (P1) | Jank on large histories | Cache `DateFormat`/`NumberFormat` per locale; group by day key | S |
| M-9 | Performance | Medium | data sources | Full JSON re-decode per change ×3 (P2) | Slow at scale | Decode cache keyed by record (only changed keys re-decoded) | M |
| M-10 | Dependencies | Medium | `pubspec.yaml` | Outdated majors, exact `file_picker` pin, unused `cupertino_icons` | Missed fixes, larger app | Controlled upgrades, one major at a time; drop `cupertino_icons` | M |
| M-11 | Dependencies | Medium | `hive`, `hive_flutter` | Unmaintained (S12) | No fixes for future SDKs | Migrate to `hive_ce` (format-compatible fork) — D-007 | M |
| M-12 | Code quality | Medium | `analysis_options.yaml` | Weak lint set (A3) | Async bugs slip through | Add strict rules, fix all findings | M |
| M-13 | Release | Medium | build docs/scripts | No obfuscation / symbol upload flow (S6) | Easier reverse-engineering | `tool/build_release.*` with `--obfuscate --split-debug-info`; documented | S |
| M-14 | Release | Medium | `ios/Runner` | No privacy manifest / localizations (R4) | App Store warnings / English system UI | Add `PrivacyInfo.xcprivacy`, `CFBundleLocalizations` | S |
| M-15 | Correctness | Medium | `add_transaction_sheet.dart:316` | Date picker lower bound 2020 (B7) | Assert/clamp on old entries | `firstDate` = min(2000, transaction date) | S |
| M-16 | CI | Medium | `.github/workflows` | Thin CI (R2) | Regressions reach main | format, analyze `--fatal-infos`, tests + coverage, Android AAB build, iOS no-codesign build | S |
| M-17 | UX | Medium | settings/reports export actions | No progress, double-trigger (U2) | Duplicate files, confusion | Busy flag + progress dialog | S |
| M-18 | Architecture | Medium | screens calling `serviceLocator` (A2) | Logic in widgets | Hard to test | Move backup/export orchestration into a `DataManagementCubit` | M |
| L-1 | Correctness | Low | `transaction_repository_impl.dart:39` | Unstable same-day order (B9) | Entries jump around | Tie-break on `createdAt` | S |
| L-2 | Product | Low | dashboard week calc | Monday week start (B10) | Week totals differ from local convention | Locale-aware first day of week (Saturday for `ar`) — D-011 | S |
| L-3 | UX | Low | `main.dart:28` | White ErrorWidget (B11) | Jarring in dark mode | Theme-neutral error widget | S |
| L-4 | UX | Low | startup failure screen | `cloud_off` icon (U4) | Misleading | Storage icon + recovery copy | S |
| L-5 | UX | Low | Excel exporter | English-only headers, enum names (U6) | Less useful export | Localized headers & values | S |
| L-6 | Security | Low | `app_lock_service.dart:184` | Non-constant-time compare (S10) | Negligible | Constant-time compare | S |
| L-7 | Docs | Low | `README.md` | Missing release/build steps (R7) | Onboarding friction | Update README | S |

## Phased implementation plan

| Phase | Scope (IDs) |
|---|---|
| **2 — Critical fixes & hardening** | H-7 (stable SDK), M-10 partial (drop unused dep, unpin file_picker), C-1, C-2, H-2, H-3, H-4, H-5, H-6, M-1, M-3, M-4, M-5, M-6, M-13, M-14, M-15, L-1, L-6 |
| **3 — Architecture** | H-1 (Money in minor units + migration v4 + backup v2), M-2/A1 typed failures, M-12 strict lints, M-18 DataManagementCubit, M-11 hive_ce, M-7 logger |
| **4 — Performance** | M-8, M-9; size analysis (`--analyze-size`) |
| **5 — UI/UX** | M-17, L-2, L-3, L-4, L-5; a11y pass (semantics/tap targets/text scale) |
| **6 — Tests & CI** | Tests for every new behavior, golden tests for core widgets, integration journey, M-16 CI |
| **7 — Release** | Release script, store compliance docs, privacy policy text, force-update decision, README (L-7), checklist |

Environment/backend items (flavors, API base URLs, interceptors, token refresh, backend rules, App Check)
are **not applicable**: the app has no network layer. Flavors are reduced to build-time identity (see D-005).

## Post-implementation independent review (2026-11-11)

A fresh reviewer agent reviewed the full diff against `origin/main`.

| # | Finding | Severity | Resolution |
|---|---|---|---|
| R1 | **Privacy-timeout lock never fired on devices.** Returning to the app, Flutter replays `hidden → inactive → resumed`; `markBackgrounded()` overwrote the timestamp on each, so the elapsed time was ~0 (pre-existing bug, not covered by tests). | High | **Fixed**: the timestamp is recorded only on the first transition; regression test reproduces the real sequence and fails on the old code. |
| R2 | Lockout uses the wall clock; moving the clock forward shortens it. | Medium | **Accepted limitation** (D-012): no trusted monotonic clock survives app restarts offline. Mitigation idea: platform `elapsedRealtime` + boot count via a channel. |
| R3 | If reading the Hive key *throws*, startup offers only Retry. | Low | **Mitigated by configuration**: `flutter_secure_storage` 10 uses `resetOnError = true`, so a broken entry is wiped and read as missing, which triggers the existing "Reset local data" recovery. |
| R4 | Records that fail to parse during migration are quarantined as metadata only (raw JSON is not kept). | Low | **Accepted** (pre-existing behavior; only malformed records). Follow-up: keep the raw value inside the encrypted quarantine box. |

Areas reported clean: Money parsing/arithmetic, backup v1/v2 restore, DecodeCache, resetLocalData, FLAG_SECURE channel, logger privacy, async lifecycle, CI workflow, DST calendar arithmetic.
