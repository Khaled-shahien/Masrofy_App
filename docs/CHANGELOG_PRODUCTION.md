# Production-Readiness Changelog

## Phase 1 — Discovery & audit

**Summary.** Read the whole repository, ran the baseline checks, and wrote `docs/AUDIT.md` (37 issues: 2 Critical, 7 High, 18 Medium, 7 Low, 3 OK/N/A notes), `docs/DECISIONS.md`, `docs/HUMAN_ACTIONS.md`, and `docs/PROGRESS.md`. Merged `origin/main` (93fb9ba) into the working branch so the work starts from the latest published state.

**Verification.** `flutter analyze`: no issues. `flutter test`: 119/119 passed. Coverage: 69.2 %.

**Behavior changes.** None.

**Risks / follow-ups.** The two Critical items (Auto Backup lock-out, `com.example` IDs) are addressed first in Phase 2.

## Phase 2 — Critical fixes & security hardening

**Summary.** Fixed both Critical issues and every High issue in engineering scope, plus most Medium correctness and security items.

| Area | Change | Audit IDs |
|---|---|---|
| Toolchain | Stable channel: Dart `^3.12.0` (language 3.12 is kept until freezed is upgraded), CI on Flutter 3.47.9 stable. Unused `cupertino_icons` removed. Repo formatted. | H-7, M-10 (partial) |
| Data safety | Android Auto Backup and device transfer disabled (`allowBackup=false`, `fullBackupContent`, `dataExtractionRules`). A startup recovery path ("Reset local data", confirmed) appears when encrypted data exists but its key is missing or invalid. | C-1 |
| Release | `com.example.masrofy` → `com.khaledshahien.masrofy` (Android namespace/applicationId, iOS bundle IDs, MainActivity package). | C-2 |
| Privacy | `FLAG_SECURE` while app lock is enabled (MethodChannel `masrofy/screen_privacy`), and an in-app privacy cover whenever the app is inactive/hidden/paused. | H-5 |
| App lock | Fails closed with a retry screen if secure storage can't be read. Arabic-Indic PIN digits are normalized. PIN fields accept digits only. Lockouts escalate 1/5/30/60 min. Constant-time hash comparison. | M-3, H-4, M-4, L-6 |
| Money | `Money` extension type (integer piasters) used everywhere. Storage schema **v4** migration rewrites records as `amountMinor`/`baseBalanceMinor`. Backup format **v2**; v1 still restores; backups from a newer schema are rejected. | H-1, M-5 |
| Input | `Money.tryParse`: Arabic digits/separators, strict thousands grouping, max 2 decimals, range 0.01–999,999,999.99, no NaN/∞. Edit pre-fills the exact amount. The date picker supports older entries. | H-2, H-3, M-15 |
| Display | Piasters shown only when fractional. Cached `NumberFormat`/`DateFormat`. | M-1, M-8 (partial) |
| Export | System "Save as" dialog for backups and Excel (user-visible location, survives uninstall). Unencrypted-backup warning. Blocking progress dialog for export/restore/delete. | H-6, M-6, M-17 |
| Ordering | Same-day transactions ordered by creation time. | L-1 |
| iOS | `PrivacyInfo.xcprivacy` registered as a resource. `CFBundleLocalizations` ar/en. | M-14 |
| Hardening | `tool/build_release.sh` / `.ps1` with `--obfuscate --split-debug-info`; R8 + resource shrinking stated explicitly. | M-13 |

**Commits.** `df6983e`, `ebde87e`, `1400c69`, `0d99b0a`, `fbae496`, `927080d`, `4a7f3d4`, `3e40c84`, `454c849`, `c7c9b96`, `a98f615`, `867eb01`.

**Verification.** `dart format` clean; `flutter analyze`: no issues; `flutter test`: 153/153 passed (was 119). `flutter build apk --debug` succeeded with the new package, `MainActivity` and manifest. Release build results are recorded below.

**Behavior changes (user-visible).**
- Amounts with piasters now show two decimals (`12.50 ج.م`); whole amounts are unchanged.
- "1,500" now means one thousand five hundred (it was saved as 1.5). Arabic digits are accepted in amount and PIN fields.
- Exporting a backup or Excel file opens the system "Save as" dialog; backups show a warning first.
- With app lock on, the app content is hidden in the app switcher, and screenshots are blocked on Android.
- After 5 wrong PINs the first lockout is now 1 minute (was 5), and repeated lockouts grow up to 60 minutes.
- On first launch after the update, local data is migrated to schema v4 (a one-time step, invisible to users). An older app version can't open the migrated data (expected for a downgrade).
- Android cloud backup of app data is off; users move devices with the Masrofy backup file.

**Risks / follow-ups.**
- The application ID must be confirmed before the first store upload (D-004).
- iOS changes (privacy manifest registration, Info.plist) can only be compiled on macOS — covered by the CI macOS job (Phase 6).
- Gradle 8.14 / AGP 8.11 / Kotlin 2.2 trigger Flutter deprecation warnings; upgrade in Phase 7.

### Phase 2 addendum — release build verification

`flutter build apk --release --obfuscate --split-debug-info` succeeded (60.8 MB universal APK, 3 ABIs; an AAB delivers a single ABI per device). Checked in the artifact: merged manifest `package=com.khaledshahien.masrofy`, `allowBackup=false`, `dataExtractionRules` set, no `debuggable`; R8 `mapping.txt` produced; the shipped `libapp.so` has no `.debug_info` section, Dart class names are obfuscated, and enum `.name` strings (used for persistence) are intact. The build's icon tree-shaker showed `CupertinoIcons` glyphs are compiled in, so the `cupertino_icons` removal was reverted.

## Phase 3 — Architecture alignment

**Summary.** Brought all features onto one error model, made the analyzer strict, and moved the remaining orchestration out of widgets.

| Change | Audit IDs |
|---|---|
| Strict lint set (async safety: `unawaited_futures`, `discarded_futures`, `cancel_subscriptions`, `close_sinks`, `only_throw_errors`, `avoid_dynamic_calls`; plus consistency rules). 97 auto-fixes, the rest by hand. **0 issues.** | M-12 |
| `TransactionsCubit` / `WalletBalancesCubit` expose typed failure enums (like Budgets/Categories); hardcoded Arabic strings removed. Dashboard/History show a load-error state with retry; delete failures show a snackbar. | M-2, A1 |
| Local `AppLogger` (PII-free, digits scrubbed, error *types* only, 200-entry ring buffer in app-private storage), wired into `FlutterError.onError`, `PlatformDispatcher.onError`, startup and every meaningful catch. "Export diagnostics" in Settings. | M-7, L-3 |
| `DataManagementController` owns backup/restore/export/delete orchestration (provided via `RepositoryProvider`); widgets no longer use the service locator for it. | M-18, A2 |
| `hive` → `hive_ce`, verified against real files written by hive 2.2.3 (encrypted box with a compacted delete, plain box). | M-11 |
| `go_router` 18; compatible upgrades; unused `mockito`/`checks`/`coverage` removed; `CategoryModel` requests JSON codegen explicitly (output byte-identical). `flutter_secure_storage` 11, `file_picker` 13, `freezed` 4, `equatable` 3 deliberately not adopted (D-018..D-022). | M-10 |

**Commits.** `26a21ba`, `b4184ac`, `9bc7d4c`, `db613a5`, `be5b0a5`, `4a74fd5`, `e6afff7`.

**Verification.** Format clean; `flutter analyze` (strict): no issues; `flutter test`: 165/165.

**Behavior changes.** Error messages for transactions and wallets now follow the app language. A failed load shows "Could not load transactions" with *Try again* instead of the empty-state onboarding text. A new Settings action: *Export diagnostics*.

**Risks / follow-ups.** In obfuscated release builds the logged error types are obfuscated; symbolize them with the archived `build/symbols` (documented in README, Phase 7). `DashboardScreen` still calls the pure `BuildDashboardSummary` use case from the service locator; that's harmless, since it has no I/O.

## Phase 4 — Performance

**Baseline and method.** No device was available, so measurements use a reproducible host benchmark (`flutter test tool/benchmarks/decode_benchmark_test.dart`: 5,000 AES-encrypted transactions, the snapshot read every watching cubit performs after each write) and the release artifact. Profile-mode device metrics (cold start, frame times) are listed in `HUMAN_ACTIONS.md`.

| Metric | Before | After |
|---|---|---|
| Snapshot read, 5,000 records (first) | 1.7–2.5 s | ~1.7 s (unchanged: one-time decode) |
| Snapshot read after a write | 1.7–2.5 s **× 3 cubits** | **2.5–6 ms**, shared by all cubits |
| Cost breakdown per record | `jsonDecode` 3 µs, model parse ~380 µs (local `DateTime` construction ≈ 84–150 µs × 3 fields) | parse only for changed records |
| History rebuild | 1 `DateFormat` construction + format per transaction | cached formatters, 1 format per day group |
| Release APK (universal, 3 ABIs) | — | 60.8 MB; arm64 `libapp.so` 8.4 MB, `libflutter.so` 11.8 MB; AAB per-device download ≈ 20–25 MB |

**Changes.** `DecodeCache` in the Hive data sources (`67025be`); cached `NumberFormat`/`DateFormat` (Phase 2, `4a7f3d4`); day-group headings formatted once (this phase).

**Not changed (by measurement).** Lists already use slivers; startup work runs behind the loading screen; assets are small. A 5,000-record first load could move to a background isolate if device profiling shows it's needed (follow-up).

**Behavior changes.** None.

## Phase 5 — UI/UX

**Summary.** The design system was already centralized (`AppTheme`, `ColorScheme`, `MasrofyThemeExtension`, spacing/radius/duration tokens) with dark mode, Arabic/English ARB localization and RTL. This phase closed the measurable gaps.

| Change | Audit IDs |
|---|---|
| Automated accessibility suite (`test/a11y`): tap targets ≥ 48dp, labeled targets, WCAG text contrast on every tab in ar/en × light/dark, and no overflow at **200 % text scale**. | a11y |
| Contrast: light income/expense amount colors 2.7–3.3:1 → 4.8–6.6:1; hero date opacity removed. | a11y |
| Layout: custom transaction row (no `ListTile` trailing overflow), flexible badge, filter header wrap, "Clear filters" moved out of `ExpansionTile.trailing`, skeleton safe at any width, shell picks rail vs bottom bar from constraints. | a11y, adaptive |
| Week starts Saturday in Arabic, Monday in English; DST-safe calendar arithmetic (fixes a 29-day April and an empty trend after the clock change). | L-2, B12 |
| Localized Excel/PDF exports (headers, types, wallets, category names). | L-5 |
| Load-error states with retry on Dashboard/History (Phase 3), blocking progress for long operations (Phase 2), Undo after deleting a transaction + light haptic. | U2, UX |

**Commits.** `450dc49`, `3872833`, `5fd7072`, and this phase's undo commit.

**Verification.** `flutter analyze` (strict): 0 issues; `flutter test`: 181/181, including 6 accessibility tests.

**Behavior changes (user-visible).**
- Income/expense amounts in the light theme are darker (same hues).
- Arabic "this week" totals and reports cover Saturday–Friday.
- Exports are in the app language.
- History: "Clear filters" is inside the filter panel; deleting shows an Undo snackbar.
- Reports in a month with a clock change now include every day.

**Not applicable.** Offline banner / connectivity auto-retry: the app makes no network requests. Skeleton loading, empty and error states already existed on Budgets, Categories, Reports and Wallets.

## Phase 6 — Testing & CI/CD

**Summary.** Raised the suite from 119 to 185 tests (plus 2 device integration tests) and turned CI into a full gate.

| Layer | Added |
|---|---|
| Unit | `Money` arithmetic/parsing, calendar weeks & DST, `DecodeCache`, `AppLogger` (scrubbing, persistence), PIN normalization/lockout escalation, v4 migration, backup v1→v2, hive 2.2.3 file compatibility, typed cubit failures, delete/undo, `DataManagementController` round trip |
| Widget | startup recovery, app-lock privacy cover, blocking progress, Arabic-digit amount entry, edit keeps fractions, localized Excel |
| Accessibility | tap targets, labels, WCAG contrast (ar/en × light/dark), 200 % text scale |
| Golden | core widgets (transaction rows, empty state, load error) in ar/en × light/dark with bundled fonts |
| Integration | onboarding; add (Arabic digits) → History → delete → Undo, on an Android emulator |

**Coverage.** Domain **81.2 %**, cubits **82.4 %** (gate: 80 %); overall 72.4 % (was 69.2 %).

**CI** (`.github/workflows/flutter-quality.yml`): quality (format, `analyze --fatal-infos`, codegen/l10n freshness, randomized tests, coverage gate) → goldens (Windows) · Android obfuscated AAB · iOS no-codesign build · emulator integration tests.

**Device measurements (Pixel 7 Pro emulator, x86_64 on Windows, profile mode).** Cold first launch after install: framework init 0.87 s, **time to first frame 2.84 s**, first frame rasterized 3.14 s. An emulator on a laptop is an upper bound; re-measure on a low-end physical device (HUMAN_ACTIONS).

**Verification.** `flutter analyze`: 0 issues; `flutter test`: 185/185; `flutter test integration_test -d emulator-5554`: 2/2.

**Risks / follow-ups.** The iOS and Linux CI jobs can only be proven on GitHub's runners (first run happens when the branch is pushed). Third-party action steps other than checkout/flutter-action are pinned by major tag, not SHA.

## Phase 7 — Production readiness

**Summary.** Release documentation and a full independent self-review.

- `docs/PRIVACY_POLICY.md`, `docs/STORE_COMPLIANCE.md` (Data safety, App Privacy, verified release permissions, SDK levels, export compliance), README release/signing/versioning/diagnostics guide, launch gap analysis (DECISIONS).
- Observability: local PII-free diagnostics with export (Phase 3); remote crash reporting deliberately omitted (D-003). Force update: N/A (D-016).
- **Independent review** by a fresh agent (AUDIT "Post-implementation review"): one High bug found and fixed — the background privacy-timeout lock never triggered on devices (R1); two low/medium items accepted and documented (R2, R4); one mitigated by configuration (R3).

**Final verification.** `dart format` clean; `flutter analyze --fatal-infos`: 0 issues; `flutter test`: **187/187**; coverage gate: domain 81.2 %, cubits 82.4 %; integration tests 2/2 on the Pixel 7 Pro emulator; obfuscated signed release APK built and inspected (Phase 2 addendum).

**Behavior changes.** With app lock on, reopening the app after more than 30 s in the background now asks for the PIN, as originally intended.
