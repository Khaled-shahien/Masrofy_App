# Phase 3 — Implementation Plan

Each task ends with: `dart format`, `flutter analyze` (0 issues), `flutter test` (all green), roadmap update, commit.

| # | Task | Depends on | Validation |
|---|---|---|---|
| T1 | Generic `RecordStore<T>` (domain) + Hive/in-memory implementations | — | data-source tests |
| T2 | Account domain + codec + presets + balance calculator | T1 | unit tests |
| T3 | Transaction & category `wallet` → `accountId` refactor (legacy decoding) | T2 | model tests incl. legacy JSON |
| T4 | Storage schema v5 migration + bootstrap + DI + seeding | T2, T3 | migration tests with v4 fixtures |
| T5 | Movements (transfer, adjustment) + use cases | T2 | invariants tests |
| T6 | Backup v3 (+ v1/v2 compatibility) | T4, T5 | backup tests |
| T7 | `AccountsCubit` + Accounts tab + editor + details + transfer + reconcile; wallet-balance screen retired | T5 | cubit + widget tests |
| T8 | Navigation restructure (Home · Activity · Accounts · Plan · Reports; Settings in app bar) | T7 | router/shell tests |
| T9 | Dashboard: total balance and accounts | T7 | widget test |
| T10 | Debts module | T1, T7 | domain + cubit + widget tests |
| T11 | Savings goals module | T1 | domain + cubit tests |
| T12 | Bills & recurring (occurrence math, mark paid idempotent, skip) | T1, T3 | schedule tests (month-end, leap year, DST) |
| T13 | Transaction search | — | filter tests |
| T14 | Dashboard: upcoming bills + debts summary | T10, T12 | widget test |
| T15 | Final audit, self-review, reports | all | full suite |

Deferred with reasons (see master roadmap): notifications, CSV import, receipts, calendar, widgets, encrypted backup.
