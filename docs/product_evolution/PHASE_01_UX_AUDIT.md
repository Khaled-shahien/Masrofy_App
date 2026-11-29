# Phase 1 — UX Audit

Reviewed from code, goldens and the a11y suites (no device session this phase).

## What works
- Arabic-first, RTL-correct layouts; Noto Sans Arabic / Noto Sans fonts bundled.
- Consistent tokens (`AppSpacing`, `AppRadii`, `AppDurations`) and a theme extension with semantic income/expense colors.
- Reduced-motion respected in page transitions; 48 dp targets and 200 % text scale verified by tests.
- Empty, loading-skeleton and load-error states exist on every tab.
- Amount masking for privacy.

## Problems

| ID | Problem | Severity | Direction |
|---|---|---|---|
| U-1 | The main question "how much money do I have, and where" has no answer anywhere. | High | Dashboard leads with total balance and per-account breakdown. |
| U-2 | Wallet balances are hidden under Settings. | High | Promote accounts to a primary tab. |
| U-3 | Information architecture has no room for new features (5 tabs: Home, History, Reports, Budgets, Settings). | High | Tabs: Home · Activity · Accounts · Plan (budgets, bills, goals, debts) · Reports; Settings via the app bar. |
| U-4 | No search in history. | Medium | Search field over note, category, account, person, amount. |
| U-5 | Lending money appears as an expense ("person transfer"), which feels wrong and inflates spending. | Medium | People-based debts screen. |
| U-6 | No way to say "my real Vodafone Cash balance is X" with an explanation; the change is silent. | Medium | Reconcile → recorded adjustment with reason. |
| U-7 | Add sheet always asks for a category even for movements that are not spending. | Medium | Type selector: Expense · Income · Transfer. |
| U-8 | Dashboard is totals-only; no upcoming obligations. | Medium | "Upcoming" card for bills due in 7 days. |

## Copy principles adopted
- Calm, non-judgmental budget copy ("You have EGP X left", "Over by EGP X"), never shaming.
- Plain words over accounting terms: "Owed to me" / "I owe", not "receivables/payables".
- Clear labels that goals are **virtual** (no money moves).
