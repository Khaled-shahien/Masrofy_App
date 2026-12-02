# Phase 9 — QA & Test Results

All numbers come from runs executed in this session.

| Run | Result |
|---|---|
| Baseline (before changes, commit `4839548`) | 334 / 334 passed; line coverage 71.7 % (10,538 / 14,705) |
| Final (commit `10bad45`) | **339 / 339 passed**; `dart format --set-exit-if-changed` clean; `flutter analyze --fatal-infos` 0 issues |
| On-device benchmark (`integration_test/large_history_benchmark_test.dart`, emulator API 36) | 1 / 1 passed; timings in Phase 6 |
| Release smoke test (signed release APK on emulator) | Passed after fixing R-1 (Phase 14) |

No test was deleted, skipped or weakened. One new host timing limit (cold decode) was turned into a recorded measurement because it measures the Windows host's date parsing, not the app; the on-device run covers that number.

## Tests added in this mission (+5)
| Test | Proves |
|---|---|
| `backup_restore_service_test` — newer fields round trip | Refunds, split parts, receipt links, weekly/custom budgets survive an encrypted backup → restore |
| `picker_cleanup_test` | Picker leftovers are deleted and unrelated cache files are kept |
| `large_history_test` (2 tests) | Every money computation on 10,000 transactions stays within its limit |
| `bootstrap_and_di_test` — dialog locale | Root-navigator dialogs use the app's language and direction, not the startup screen's |
Existing tests were extended: split rows not flagged early, licenses page opens, tour copy uses the consistent name.

## Coverage of the required journeys
| Journey | Where |
|---|---|
| Fresh install → onboarding → main screen | `onboarding_flow_test` (integration), release smoke test |
| Accounts, wallet, transfer | accounts cubit/service tests, add-sheet transfer tests |
| Expense / income / edit / delete + undo | `transaction_journey_test`, `history_screen_test`, `widget_test` |
| Budget, debt, repayment, recurring | `budget_*`, `plan_services_test`, `plan_screen_test` |
| Reports, search | `build_report_test`, reports widget tests, history search test |
| AR/EN, light/dark | a11y suite (4 combinations), goldens |
| Restart / persistence | Hive data-source tests, migration tests, release smoke test (relaunch) |
| Offline | The app has no network code or permission |
| Backup / restore / corrupted files | `backup_restore_service_test`, `backup_encryption_test` |
| Existing-database upgrade | `storage_migration_manager_test` (v3→v5, v4→v5) |
| Edge cases (zero, huge, Arabic digits, invalid dates, duplicates) | `money_test`, `csv_import_test`, `recurrence_schedule_test`, `split_transaction_test` |

## Not executed (environment limits)
- Low storage during a write, process kill mid-restore, permission revoked from system settings: UNVERIFIED (need a device session).
- iOS anything: UNVERIFIED (no Mac).
