# Phase 2 — Feature Roadmap (prioritized)

Scores: Value / Egypt relevance / Effort (L-M-H) / Risk. The live status lives in `MASROOFY_MASTER_ROADMAP.md`.

## Critical (P0)
| Feature | Value | Egypt | Effort | Notes |
|---|---|---|---|---|
| Flexible accounts (types, presets, opening balance, archive, colors) | ★★★ | ★★★ | H | Replaces the wallet enum; schema v5 migration. |
| Transfers between own accounts | ★★★ | ★★★ | M | InstaPay → Vodafone Cash is daily behavior. |
| Reconcile / adjust balance with reason | ★★★ | ★★ | L | Replaces hidden base-balance rewrite. |
| Correct totals (transfers/adjustments excluded) | ★★★ | ★★★ | L | Enforced by type separation. |
| Accounts tab + dashboard total balance | ★★★ | ★★★ | M | Answers the #1 question. |
| Backup v3 including all new data | ★★★ | ★★ | M | No data left out of backups. |

## High (P1)
| Feature | Value | Egypt | Effort | Notes |
|---|---|---|---|---|
| Debts & lending (people, partial repayments) | ★★★ | ★★★ | M | |
| Bills & recurring payments (mark paid, idempotent) | ★★★ | ★★★ | M | Electricity, internet, rent, installments. |
| Savings goals (virtual, contributions, withdrawals) | ★★ | ★★ | M | |
| Transaction search | ★★ | ★★ | L | |
| Dashboard: debts, upcoming bills, goals | ★★ | ★★ | L | |
| Credit card accounts (limit, available credit) | ★★ | ★★ | L | Part of accounts. |

## Medium (P2)
Calendar view of activity and dues · CSV export/import with mapping · Weekly / custom budget periods · Duplicate transaction · Refund type · Account-level reports · Dashboard widget visibility.

## Optional
Receipt attachments (needs image picker + storage policy) · Home-screen widgets · App shortcuts · Hijri date display.

## Future
Local notifications (bills, budgets) — needs `flutter_local_notifications` + `timezone` + platform setup, deferred (D-031) · Encrypted backups (D-009) · Open-banking integrations if officially available · Optional encrypted cloud sync · Shared household budgets · Optional AI insights (opt-in, on-device or transparent).
