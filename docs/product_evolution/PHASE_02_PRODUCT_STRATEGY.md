# Phase 2 — Product Strategy

## Positioning
Masroofy is a **private, offline-first money companion for Egypt**: it answers "how much do I have, where is it, where did it go, and what is coming" in a few seconds, in Arabic first. No account, no cloud, no bank credentials.

## Product pillars
1. **Know your money** — accounts (cash, wallets, bank, cards) with exact balances.
2. **Log in seconds** — expense, income and transfer from one sheet.
3. **Plan calmly** — budgets, bills, goals.
4. **People & debts** — the Egyptian reality of lending between family and friends.
5. **Private by design** — encrypted on device, app lock, no trackers.

## Accounting rules (the contract every feature follows)

| Event | Affects account balance | Counts as income/expense in reports & budgets |
|---|---|---|
| Expense | − on its account | Expense |
| Income | + on its account | Income |
| Transfer A → B | − A, + B | **No** |
| Balance adjustment (reconcile) | ± on its account, with reason | **No** |
| Lend money (debt "owed to me" principal) | − on the chosen account (optional) | **No** |
| Repayment received | + on the chosen account (optional) | **No** |
| Borrow money ("I owe" principal) | + on the chosen account (optional) | **No** |
| Repayment paid | − on the chosen account (optional) | **No** |
| Goal contribution | **None** (virtual goal) | **No** |
| Recurring reminder | **None** until the user marks it paid, which records a real transaction | Only once recorded |
| Credit-card purchase | − on the card (balance goes negative = debt) | Expense |
| Paying the card from bank | Transfer bank → card | **No** |

Balance of an account = opening balance + Σ income − Σ expense + Σ incoming movements − Σ outgoing movements.
Net position = Σ asset accounts + Σ liability accounts (card balances are negative) + owed-to-me − I-owe is **not** mixed into "available money"; the dashboard shows them separately.

## Out of scope (now)
Bank sync, SMS parsing, cloud sync, AI advice, shared household budgets, investment tracking. See roadmap "Future".
