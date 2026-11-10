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
