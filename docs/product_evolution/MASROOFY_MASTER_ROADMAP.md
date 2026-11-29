# Masroofy — Master Roadmap (source of truth)

**Vision:** a private, offline-first, Arabic-first money companion for Egypt that answers "how much do I have, where is it, where did it go, and what is coming" in seconds.

**Resume rule:** read this file, then the `PHASE_03_*` docs. Do not redo `[x]` tasks. Status: `[ ]` not started · `[-]` in progress · `[x]` done · `[!]` blocked.

Baseline (2026-11-29, before any change): `flutter analyze` 0 issues · `flutter test` 187/187 passed.

## Phases
- [x] Phase 0 — Skills & tooling (`PHASE_00_SKILLS_AND_TOOLING.md`)
- [x] Phase 1 — Audit (`PHASE_01_*.md`)
- [x] Phase 2 — Research & strategy (`PHASE_02_*.md`)
- [x] Phase 3 — Architecture & plan (`PHASE_03_*.md`)
- [-] Phase 4/5 — Implementation with per-task validation
- [ ] Phase 6 — Final audit & reports

## Tasks (P0 → P2)

| # | Pri | Task | Status | Validation | Result |
|---|---|---|---|---|---|
| T1 | P0 | Generic RecordStore | [ ] | data tests | |
| T2 | P0 | Account domain, presets, balance calculator | [ ] | unit tests | |
| T3 | P0 | wallet → accountId refactor | [ ] | model tests | |
| T4 | P0 | Schema v5 migration + seeding | [ ] | migration tests | |
| T5 | P0 | Transfers & adjustments | [ ] | invariant tests | |
| T6 | P0 | Backup v3 | [ ] | backup tests | |
| T7 | P0 | Accounts UI (tab, editor, details, transfer, reconcile) | [ ] | cubit/widget tests | |
| T8 | P0 | Navigation restructure | [ ] | shell tests | |
| T9 | P1 | Dashboard balances | [ ] | widget test | |
| T10 | P1 | Debts | [ ] | tests | |
| T11 | P1 | Savings goals | [ ] | tests | |
| T12 | P1 | Bills & recurring | [ ] | tests | |
| T13 | P1 | Transaction search | [ ] | tests | |
| T14 | P1 | Dashboard upcoming bills & debts | [ ] | widget test | |
| T15 | — | Final audit & reports | [ ] | full suite | |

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

## Next task
T1.
