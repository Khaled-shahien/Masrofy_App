# Final QA Report — Product Evolution

Date: 2026-11-29. All numbers below come from commands actually run on this machine (Windows 11, Flutter 3.47.9). See "Final verification run" for the last full run.

## 1. Test inventory added

| Area | File | What it proves |
|---|---|---|
| Balances & accounting rules | `test/domain/usecases/accounts/account_balances_test.dart` | Balance formula across transactions, transfers, adjustments and debts; card debt never counted as available; archived/excluded accounts; transfers never reach reports or dashboard totals. |
| Account operations | `test/domain/usecases/accounts/account_service_test.dart` | Default cash seeding is idempotent; name validation; credit limit only on cards; same/archived account transfers rejected; transfer edit keeps ID; reconcile records the signed difference or nothing; accounts with history cannot be deleted; references cleared on delete. |
| Codecs | `test/data/models/feature_record_codecs_test.dart` | Round-trip of all five new record types; malformed movements rejected; legacy `wallet` read as account ID, unknown wallet rejected. |
| Migration | `test/core/storage/migrations/storage_migration_manager_test.dart` | v4→v5: accounts created with identical balances, transactions/categories re-encoded, legacy box kept, rerun creates no duplicates. v3→v5 regression (F-2). |
| Backup | `test/data/backup/backup_restore_service_test.dart` | v3 content, replace/merge, duplicate IDs, unknown-account rejection, dangling optional references cleared, v1/v2 conversion to accounts, rollback on write failure, delete-all restores defaults. |
| Recurrence | `test/domain/usecases/recurring/recurrence_schedule_test.dart` | Month-end clamping, leap years, intervals, Egypt DST weeks, end date / limit, skip/paid handling, deterministic IDs. |
| Debts / goals / bills | `test/domain/usecases/plan/plan_services_test.dart` | Lending and repayment move only account balances; over-repayment refused; goal math incl. monthly need; marking a bill paid twice creates one transaction; overdue/due-soon/paused/finished states; category-type validation. |
| Cubits | `test/presentation/cubits/accounts/accounts_cubit_test.dart` | Reactive balances; typed failures; delete + undo for movements. |
| Widgets | `test/presentation/screens/plan/plan_screen_test.dart` | Record a loan and partial repayment through the UI (over-repayment message shown); create a goal and contribute; bills empty state. |
| Search | `test/domain/entities/transaction_filter_test.dart` | Arabic category names and account names are searchable. |
| Existing suites | a11y, goldens, startup/DI, screens | Updated for the new navigation and account names; WCAG contrast, 48 dp targets and 200 % text scale still pass on every tab (a dashboard overflow found by this suite was fixed). |

## 2. Defects found and fixed during QA
1. Dashboard account strip overflowed at 200 % text scale → replaced by wrapping chips.
2. v3→v5 upgrade lost wallet references (F-2 in the security review).
3. Dangling optional account references broke restore of the user's own backup (F-1).
4. A DST assertion in a new test assumed midnight exists on Egypt's spring-forward day; the calendar-date logic was right, the test was corrected.

## 3. Not covered (stated plainly)
- No run on a physical device or emulator in this session; the two existing emulator integration tests were not re-run.
- No new integration tests for the end-to-end account/debt/bill flows (widget tests cover them in-process).
- iOS untested locally.

## 4. Final verification run
See `FINAL_RELEASE_READINESS.md` §1 for the exact command results.
