# Phase 3 — Database Plan

## Decision D-027: stay on Hive CE (no SQLite/drift migration)
- The data set is personal-scale; whole-box snapshots with the decode cache read 5,000 records in a few ms.
- Encryption, migrations, quarantine, and a hive 2.2.3 compatibility test already exist and protect real users' data.
- A drift migration would rewrite the entire data layer and its tests for no user-visible gain today. Revisit if histories exceed ~50k rows or relational queries become necessary.

## Schema v5 (2026-11)

New encrypted boxes:

| Box | Record |
|---|---|
| `accounts_v1` | `{id, name, kind, presetId?, openingBalanceMinor, creditLimitMinor?, colorValue, iconKey, sortOrder, isArchived, includeInTotal, note?, createdAt, updatedAt}` |
| `movements_v1` | `{id, kind: transfer|adjustment, amountMinor (>0), fromAccountId?, toAccountId?, date, note?, createdAt, updatedAt}` |
| `debts_v1` | `{id, personName, direction: owedToMe|iOwe, dueDate?, note?, isArchived, createdAt, updatedAt, entries: [{id, kind: principal|repayment, amountMinor, date, accountId?, note?}]}` |
| `goals_v1` | `{id, name, targetMinor, deadline?, iconKey, colorValue, linkedAccountId?, isArchived, createdAt, updatedAt, entries: [{id, amountMinor (signed), date, note?}]}` |
| `recurring_v1` | `{id, title, type, amountMinor, isVariableAmount, categoryId, accountId?, frequency, interval, startDate, endDate?, occurrenceLimit?, skippedDates[], isPaused, createdAt, updatedAt}` |

Changed records (read both encodings, write the new one):

| Record | Change |
|---|---|
| Transaction | `wallet: cash|instaPay|vodafoneCash` → `accountId: String?`; new optional `recurringId`. |
| Category | `defaultWallet` → `defaultAccountId`. |

Legacy wallet → account ID mapping (deterministic so the migration is idempotent and v1/v2 backups resolve):
`cash → acc_cash`, `instaPay → acc_instapay`, `vodafoneCash → acc_vodafone_cash`.

## Migration `accounts-v5`
1. Open the five new boxes with the existing cipher.
2. If `accounts_v1` is empty, create legacy accounts:
   - `acc_cash` "Cash" when any transaction used the cash wallet (or any data exists);
   - `acc_instapay`, `acc_vodafone_cash` when a wallet balance record or a transaction references them; opening balance = the stored calibrated base balance, so **the displayed balance is identical before and after**.
3. Re-encode transactions and categories (models map the legacy `wallet` field).
4. Leave `wallet_balances_v2` untouched (read-only legacy, kept for rollback/forensics).
5. Write `schemaVersion = 5`.
Every step is idempotent; a crash mid-way re-runs safely. Covered by migration tests with v4 fixtures.

Fresh installs get a single `acc_cash` account seeded at startup.

## Backup format v3
Adds `accounts`, `movements`, `debts`, `goals`, `recurring`. v1/v2 files still restore: legacy wallet fields resolve to the legacy IDs and missing accounts are synthesized from `walletBalances`. Validation rejects movements/transactions referencing unknown accounts, and recurring rules with unknown categories.

## Integrity rules (enforced in use cases)
- Transfer: from ≠ to, both exist and are not archived, amount > 0.
- Adjustment: exactly one side.
- Archiving an account keeps its history; deleting an account is allowed only when it has no activity.
- Deleting a category used by a recurring rule is blocked (categories are hidden, not deleted, today).
