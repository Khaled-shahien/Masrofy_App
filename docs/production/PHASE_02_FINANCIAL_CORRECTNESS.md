# Phase 2 — Financial Logic & Data Integrity

Date: 2026-12-02. Method: code review of every money path plus the test suite (each line below names the tests that prove it). Nothing here was taken from earlier reports without re-checking the code.

## 2.1 Representation and precision
| Rule | Implementation | Proof |
|---|---|---|
| No floating-point money | `Money` = `int` piasters (extension type). Doubles appear only for chart pixels and ratios. | `money_test`; grep shows no `double` arithmetic on amounts in domain/data |
| Exact parsing | `Money.tryParse`: Arabic-Indic digits, `٫`/`٬`, grouped thousands only in groups of 3, at most 2 decimals, max 999,999,999.99 | `money_test`, `widget_test` (Arabic digits, comma not a decimal) |
| Import parsing | CSV amounts rejected rather than guessed (`1.234`, `1,5`, `1.250,50`) | `csv_import_test` |
| Formatting never changes values | Display goes through `formatMoney` and stored values are untouched; "hide amounts" masks only the text | formatter tests |
| Large values | Per-entry max 999,999,999.99; sums are 64-bit ints (headroom of about 9×10^16 piasters) | `money_test` |
| Percentages | Insights use exact integer rounding (`(part×100 + whole/2) ÷ whole`) | `spending_insights_test` |

## 2.2 How each movement affects money (single source of truth)
| Record | Account balance | Spending totals | Income totals |
|---|---|---|---|
| Expense | − amount | + amount | — |
| Refund (expense flag) | + amount | − amount (budget spent floored at 0) | never |
| Income | + amount | — | + amount |
| Split purchase | each part is an expense | per category | — |
| Transfer | − from, + to | never | never |
| Balance update (adjustment) | ± difference on one account | never | never |
| Debt principal / repayment with an account | moves the account | never | never |
| Savings goal entry | none (virtual goal) | never | never |
| Bill "Mark paid" | creates one expense or income with a deterministic ID | as that transaction | as that transaction |

All totals call `balanceEffect` / `expenseEffect` / `incomeEffect` on `FinancialTransaction`: Home, reports, budgets, calendar, insights and account balances. Proof: `refund_test`, `account_balances_test`, `account_service_test`, `plan_services_test`, `split_transaction_test`, `build_report_test`.

## 2.3 Balances
- Balance = opening balance + Σ transaction effects + movements + debt entries (`buildAccountsOverview`). Nothing is cached, so editing or deleting a record can never leave a stale balance.
- Archived accounts keep their history; excluded-from-total accounts are excluded from the available total only. A credit card's negative balance is debt, never available money. Available credit = limit + balance. (`account_balances_test`)
- Transfers: same account or archived account rejected; both sides written as one record, so a transfer cannot be half-saved. (`account_service_test`)
- Deleting an account in use is blocked; optional references are cleared first (fix F-1 from the previous audit). (`account_service_test`)
- Negative balances are allowed (overdrafts and cards are real). That is a product rule, not a defect.

## 2.4 Duplicates and idempotency
- Paid bill occurrence ID = `rec_<rule>_<yyyymmdd>`, so paying twice overwrites. (`recurrence_schedule_test`)
- CSV rows get IDs `csv_<file hash>_<line>`, and matching saved rows are skipped one for one. (`csv_import_test`)
- Split parts get IDs `<group>_p<n>`. Saving writes all parts in one batch, then removes leftover parts. (`split_transaction_test`)
- Restore validates unique IDs and references before writing, and rolls back on failure. (`backup_restore_service_test`)
- Double taps: save buttons are disabled while `isSaving`, and the CSV import button is disabled while importing.

## 2.5 Dates
- Calendar math uses `DateTime(y, m, d ± n)`, never `Duration` days, so DST days are safe. Egypt's spring-forward day is tested (`month_calendar_test`, `recurrence_schedule_test`).
- Month-end clamping (31 Jan → 28/29 Feb), leap years and yearly rules: `recurrence_schedule_test`.
- Week start follows the language (Saturday for Arabic, Monday for English) for the dashboard, reports, weekly budgets and the calendar (D-011, D-036).
- Range checks: bounds are local midnights, so comparing the raw timestamp equals comparing its calendar day. The optimisation in A-1 relies on this, and it is covered by the existing report and budget tests (all still passing).

## 2.6 Persistence and migrations
- Schema v5 migrations are ordered, idempotent, keep the legacy box, and quarantine malformed records instead of crashing (`storage_migration_manager_test`, v3→v5 and v4→v5 cases).
- New fields added since then (`isRefund`, `receiptId`, `splitGroupId`, budget `cadence/startDate/endDate`) are optional keys. Older records read with defaults, and invalid combinations are rejected (refund on income, refund in a split, weekly budget without a start, custom range end before start). Proven by codec tests and the new backup round-trip test.

## 2.7 Tests added in this phase
- `backup_restore_service_test`: "newer fields survive a backup round trip unchanged" (encrypted backup → replace restore → identical split parts, refund, receipt link, weekly and custom budgets).
- `test/performance/large_history_test.dart`: 10,000-transaction timing guard for every money computation (also an anti-regression for A-1).

## Result
No incorrect calculation, double counting or data-loss path was found. The one integrity-adjacent weakness was missing proof for the newer fields' backup round trip, and that test now exists and passes.
