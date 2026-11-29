# Phase 3 — Target Architecture

## Principles
- Keep the existing layering (`domain` pure Dart → `data` Hive/in-memory → `presentation` Cubits/widgets) and get_it composition root. No state-management migration (Cubits work, are tested, and are understood).
- **Correctness by construction:** money movements that are not income/expense live in their own entities, so reports and budgets, which read `FinancialTransaction` only, cannot count them by mistake.
- One generic persistence primitive for new feature records to avoid five copies of the same data-source code.

## Feature modules

| Module | Domain | Data | Presentation |
|---|---|---|---|
| Accounts | `Account`, `AccountKind`, `AccountPreset`, `AccountMovement` (transfer / adjustment), `AccountBalanceCalculator`, use cases `SaveAccount`, `ArchiveAccount`, `RecordTransfer`, `ReconcileAccount` | `RecordStore<Account>`, `RecordStore<AccountMovement>` | `AccountsCubit` (app-wide), Accounts tab, account editor, account details (activity), transfer sheet, reconcile dialog |
| Debts | `Debt`, `DebtDirection`, `DebtEntry` | `RecordStore<Debt>` | `DebtsCubit`, Debts screen, debt details, repayment sheet |
| Goals | `SavingsGoal`, `GoalEntry` | `RecordStore<SavingsGoal>` | `GoalsCubit`, Goals screen |
| Bills & recurring | `RecurringPayment`, `RecurrenceFrequency`, `RecurrenceSchedule` (pure occurrence math), `BillOccurrence` | `RecordStore<RecurringPayment>`; paid occurrences are real transactions with deterministic IDs | `BillsCubit`, Bills screen, "mark paid" sheet |
| Plan hub | — | — | `PlanScreen` with segments Budgets · Bills · Goals · Debts |

### Generic record store
```dart
abstract interface class RecordStore<T> {      // domain
  Stream<List<T>> watchAll();
  Future<List<T>> getAll();
  Future<void> save(T record);
  Future<void> delete(String id);
  Future<void> replaceAll(Iterable<T> records);  // backup restore
}
```
`HiveRecordStore<T>` (JSON strings in an encrypted box, `DecodeCache`) and `InMemoryRecordStore<T>` implement it in `data/`. Codecs are hand-written `toJson`/`fromJson` in `data/models` with strict validation (records failing validation are quarantined by the migration manager like today).

## Navigation (go_router, StatefulShellRoute)

| Tab | Route | Content |
|---|---|---|
| Home | `/dashboard` | Total balance, accounts strip, month cash flow, upcoming bills, debts summary, recent activity |
| Activity | `/history` | Transactions with search + filters |
| Accounts | `/accounts` | Accounts grouped by kind; totals (available money, card debt) |
| Plan | `/plan` | Budgets · Bills · Goals · Debts |
| Reports | `/reports` | Existing reports |
| Settings | `/settings` (pushed from the app-bar) | Existing settings + Categories |

Pushed routes: `/accounts/:id`, `/settings/categories`, `/settings/onboarding`.

## State
- `TransactionsCubit` (app-wide, existing) and new `AccountsCubit` (app-wide) are provided above the shell, because Home, Activity and Accounts all read them.
- Plan cubits (`BudgetsCubit`, `BillsCubit`, `GoalsCubit`, `DebtsCubit`) are created by their screens.

## Security architecture
Unchanged: every new box uses the existing AES cipher; no new permissions; no network. Account editor intentionally has no field for full card numbers, PINs or passwords.

## Testing strategy
- Domain: occurrence math, balance calculator, debt remaining, goal progress, accounting-rule invariants (transfers never in reports).
- Data: codecs (round-trip, legacy decoding, validation), migration v4→v5 with real legacy JSON, backup v2→v3 restore.
- Cubits: bloc_test for each new cubit.
- Widgets: Accounts tab, Plan screens, RTL + dark smoke, a11y guideline suite extended.
