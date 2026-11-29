# Masroofy — Master Roadmap (source of truth)

**Vision:** a private, offline-first, Arabic-first money companion for Egypt that answers "how much do I have, where is it, where did it go, and what is coming" in seconds.

**Resume rule:** read this file, then the `PHASE_03_*` docs. Do not redo `[x]` tasks. Status: `[ ]` not started · `[-]` in progress · `[x]` done · `[!]` blocked.

Baseline (2026-11-29, before any change): `flutter analyze` 0 issues · `flutter test` 187/187 passed.

## Phases
- [x] Phase 0 — Skills & tooling (`PHASE_00_SKILLS_AND_TOOLING.md`)
- [x] Phase 1 — Audit (`PHASE_01_*.md`)
- [x] Phase 2 — Research & strategy (`PHASE_02_*.md`)
- [x] Phase 3 — Architecture & plan (`PHASE_03_*.md`)
- [x] Phase 4/5 — Implementation with per-task validation
- [x] Phase 6 — Final audit & reports (`FINAL_*.md`)

## Tasks (P0 → P2)

| # | Pri | Task | Status | Validation | Result |
|---|---|---|---|---|---|
| T1 | P0 | Generic RecordStore | [x] | data tests | `RecordStore<T>` + Hive/in-memory impls; covered via backup and cubit tests |
| T2 | P0 | Account domain, presets, balance calculator | [x] | unit tests | `account_balances_test` (balances, card debt, archived, exclusion) |
| T3 | P0 | wallet → accountId refactor | [x] | model tests | Legacy `wallet`/`defaultWallet` decoded to account IDs; unknown values still quarantined |
| T4 | P0 | Schema v5 migration + seeding | [x] | migration tests | `accounts-v5` migration test: identical balances, idempotent rerun, legacy box kept |
| T5 | P0 | Transfers & adjustments | [x] | invariant tests | `AccountService` tests: same/archived accounts rejected, reconcile signed diff, delete-in-use blocked |
| T6 | P0 | Backup v3 | [x] | backup tests | v3 round-trip, v1/v2 → accounts, unknown-account validation, rollback |
| T7 | P0 | Accounts UI (tab, editor, details, transfer, reconcile) | [x] | cubit/widget tests | `AccountsCubit` tests; Transfer mode in the add sheet |
| T8 | P0 | Navigation restructure | [x] | shell tests | Home · Activity · Accounts · Plan · Reports; Settings in the app bar; a11y suite passes on every tab |
| T9 | P1 | Dashboard balances | [x] | a11y + widget tests | Total balance card with account chips (wraps at 200 % text), card debt line |
| T10 | P1 | Debts | [x] | service + widget tests | People-based debts, partial repayments, optional account, never income/expense |
| T11 | P1 | Savings goals | [x] | service + widget tests | Virtual goals, contributions/withdrawals, monthly need |
| T12 | P1 | Bills & recurring | [x] | schedule + service tests | Weekly/monthly/yearly, installments (count), skip, pause, idempotent mark-paid |
| T13 | P1 | Transaction search | [x] | filter tests | Search now matches localized (Arabic) category names and account names, not only stored English names; Activity tab gains a Transfers & adjustments view with edit/delete-undo |
| T14 | P1 | Dashboard upcoming bills & debts | [x] | a11y suite | Due-within-7-days bills and debt totals on Home |
| T15 | — | Final audit & reports | [x] | full suite | Fixed F-1 (dangling account refs broke restore) and F-2 (v3→v5 upgrade lost wallets); 4 final reports written |

## Deferred (decision recorded)
| Item | Why |
|---|---|
| Local notifications | New native plugin + timezone data + permissions; needs device testing (D-031). |
| CSV import | Needs a mapping UI; P2. |
| Receipts / attachments | Image storage policy + picker plugin; P2. |
| Calendar view | P2, after bills. |
| Encrypted backups | D-009 still open. |
| Bank/wallet integrations | No official public API exists (market research). |

## Decisions log (new)
- D-026 Legacy wallets map to deterministic accounts `acc_cash`, `acc_instapay`, `acc_vodafone_cash`; legacy "person transfer" expenses stay expenses (history is not reinterpreted).
- D-027 Stay on Hive CE.
- D-028 Non-income/expense money movements are separate entities (correctness by construction).
- D-029 Goals are virtual; contributions never change account balances.
- D-030 Bills never auto-record; "Mark paid" creates a transaction with a deterministic ID (idempotent).

## Completed log
- 2026-11-29 · T1–T7 · `flutter analyze` 0 issues · `flutter test` 208/208 passed (baseline 187).

- 2026-11-29 · T8–T12, T14 · `flutter analyze` 0 issues · `flutter test` 220/220 passed.

- 2026-11-29 · T13 + transfers in Activity · analyze 0 issues · 221/221 passed.

- 2026-11-29 · T15 · analyze 0 issues · 223/223 passed · coverage 67.0 % · release APK built.

## Next task
New milestone (needs owner go-ahead): N1 local notifications for bills and budgets → N2 encrypted backups → N3 CSV import → N4 calendar view.
