# Architecture Decisions of the Evolution

The project keeps one decision log, `docs/DECISIONS.md`. The entries added by
this work are D-045 to D-053; they are not repeated here. This page explains how
the new parts fit together.

## What stayed

Layers (`presentation → domain → data`), Cubits, `get_it`, `go_router`, Hive CE,
storage schema v5 and backup format v3. **No package was added** and no data
migration was needed.

## New parts

| Part | Where | Depends on |
|---|---|---|
| Spending outlook | `domain/usecases/outlook` | accounts overview, bill rules, transactions |
| One-line entry | `domain/usecases/transactions/quick_entry.dart` | the user's names and earlier notes |
| Month review | `domain/usecases/insights/month_review.dart` | transactions |
| Balance history | `domain/usecases/accounts/balance_history.dart` | accounts, movements, debts, transactions |
| Unsaved entries | `domain/usecases/backup` | transactions, last backup date |
| Money circles | `domain/entities/debt.dart`, `domain/usecases/debts` | the existing debt record |
| Quick-add requests | `presentation/quick_add` | nothing; the shell listens |
| Launcher bridge | `core/launcher`, Kotlin `QuickAdd*` | one method channel, `masrofy/quick_add` |
| Shared layout widgets | `presentation/widgets/layout` | design tokens |

All calculations are pure functions that take "now" as a parameter. That is why
they are tested without a device, a clock or a database.

## Three patterns worth keeping

1. **Derive, do not store.** Safe to spend, balance history, month review, split
   rows and the due dates of circles are computed from records that already
   exist. Nothing can go out of date and old backups benefit at once.
2. **One way in.** Shortcut, widget, notification and button raise the same
   request; the shell decides when to open the sheet. App lock and onboarding
   therefore apply to all of them.
3. **Due dates share one language.** Circles become virtual `RecurringPayment`
   rules (`circleRules`). The outlook, calendar and reminders did not need a
   second implementation. The ids start with `circle_`, and the rules never
   create a transaction.

## Accepted trade-offs

- Home and Plan each keep a `BudgetsCubit` (T-6). Plan can show another month
  while Home always shows the current one, so sharing one would mix their
  states. The measured cost is in `PERFORMANCE_OPTIMIZATION_REPORT.md`.
- `add_transaction_sheet.dart` and `settings_screen.dart` are still long (T-5).
  The export and passphrase parts were moved out of settings; the rest is form
  code that is read together.
- An older app version that opens a newer backup shows a circle as a plain debt.
