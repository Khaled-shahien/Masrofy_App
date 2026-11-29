# Phase 1 — Codebase Audit

Date: 2026-11-29. Baseline: `flutter analyze` → **No issues**; test suite at the start of this phase is recorded in the master roadmap.
The earlier hardening audit (`docs/AUDIT.md`) remains valid; this audit looks at the code through the lens of the product expansion.

## 1. Architecture as found

```
lib/
  app/          MaterialApp, async bootstrap with retry
  core/         storage (Hive CE, AES boxes, key in secure storage, versioned migrations v4, quarantine),
                security (PIN, biometrics, screen privacy), settings, theme tokens, diagnostics
  data/         JSON models, Hive + in-memory data sources (DecodeCache), repositories, backup, export
  domain/       entities, repository interfaces, use cases, Money value object (integer piasters)
  presentation/ Cubits, screens (dashboard, history, reports, budgets, settings), widgets, shell
  routing/      go_router StatefulShellRoute with 5 tabs
  di/           get_it composition root
```

Strengths worth preserving:
- **Money is exact** (`Money` extension type over `int` piasters).
- **Encrypted local storage** with a tested, ordered migration manager and record quarantine.
- **Consistent data-source pattern**: Hive implementation + in-memory twin for tests, snapshot streams with a decode cache.
- **Typed failures** in cubits, strict lints, a11y test suites, goldens, CI pipeline.

## 2. Structural limits blocking the product vision

| ID | Finding | Impact |
|---|---|---|
| A-1 | Wallets are a hard-coded enum `WalletType {cash, instaPay, vodafoneCash}`. Only InstaPay and Vodafone Cash balances are computed; cash is never tracked. | Cannot add bank accounts, e& Cash, Orange Cash, cards, savings, or custom accounts. Blocks "how much money do I have". |
| A-2 | `TransactionType` is only `income`/`expense`. | No transfers between own accounts, no balance adjustments, no debt movements. Users today must fake transfers as income+expense, which inflates reports. |
| A-3 | Wallet balance calibration rewrites a hidden "base balance" (`SetWalletCurrentBalance`). | No audit trail for corrections; the user can't see why a balance changed. |
| A-4 | Debts exist only as an expense category with `personName` (`CategoryBehavior.personTransfer`). | Lending is counted as spending; there is no "who owes me" view or repayment tracking. |
| A-5 | No recurring transactions, bills, savings goals, calendar. | Core P1 features missing. |
| A-6 | History filter has no free-text search. | Finding a transaction requires scrolling. |
| A-7 | Category has `defaultWallet: WalletType?`. | Must become an account reference. |

## 3. Code quality

- Lint-clean with strict rules; no god classes in domain. Screens are large (`settings_screen.dart` 1,152 lines, `reports_screen.dart` 1,055, `budgets_screen.dart` 810, `history_screen.dart` 808) but split into private widgets; acceptable, new features go into their own files.
- `TransactionsCubit` is app-wide and shared by dashboard and history — appropriate.
- Backup/restore is central and must learn about every new box (risk of silently dropping new data in backups if forgotten — mitigated by tests).

## 4. Database

Hive CE boxes holding JSON strings, AES-encrypted. Schema v4. Full in-memory snapshots per box with decode caching (5,000 records: 2.5–6 ms per read after a write). Fine for personal-finance scale (tens of thousands of rows). See PHASE_03_DATABASE_PLAN for the decision to stay on Hive.

## 5. Tests

55 test files: models, data sources, migrations, backup, use cases, cubits, screens, a11y, goldens, startup/DI, plus 2 integration tests. Every new feature must add domain + data + cubit tests at least.

## 6. Verdict

Evolve, do not rewrite. The data layer and Money type are solid; the domain model must grow from "wallet enum + income/expense" to "accounts + movements + debts + goals + recurring rules", with a safe v5 migration.
