# Phase 1 — Feature Inventory

Status legend: ✅ works · ⚠️ partial/limited · ❌ missing

| Feature | Status | Notes |
|---|---|---|
| Expense / income entry | ✅ | Bottom sheet, category, wallet, date, note, person name. Arabic digits accepted. |
| Edit / delete / undo delete | ✅ | Undo snackbar after delete. |
| History with filters | ⚠️ | Type, category, wallet, date range. No text search, no sort options. |
| Categories (default + custom, hide, default wallet) | ✅ | Egyptian default catalog. No subcategories. |
| Wallets | ⚠️ | Three fixed wallets; balance only for InstaPay and Vodafone Cash; calibration by hidden base balance. |
| Transfers between accounts | ❌ | |
| Balance adjustments with reason | ❌ | |
| Monthly category budgets | ✅ | Monthly only; safe/approaching/exceeded. |
| Dashboard | ⚠️ | Today/week/month income-expense totals. No balances, debts, bills or goals. |
| Reports | ✅ | Period, category breakdown, trend, Excel/PDF export. |
| Savings goals | ❌ | |
| Debts / lending | ⚠️ | Only as an expense category with person name — miscounts lending as spending. |
| Recurring transactions / bills | ❌ | |
| Calendar | ❌ | |
| Search | ❌ | |
| CSV import | ❌ | |
| Excel / PDF export | ✅ | |
| JSON backup / restore (replace/merge) | ✅ | Unencrypted with warning (D-009). |
| Notifications | ❌ | |
| App lock (PIN + biometrics), app-switcher privacy | ✅ | |
| Hide amounts toggle | ✅ | |
| Onboarding | ✅ | Language + intro; no account setup. |
| Arabic / English, RTL, dark/light/system | ✅ | |
| Diagnostics export | ✅ | Local, PII-free. |

## Broken or misleading behavior found

1. **Lending counted as spending** (`personTransfer` category is an expense). Fixed by the Debts feature, which records loans as account movements, not expenses.
2. **Cash is never tracked as a balance** even though the add sheet defaults to the cash wallet.
3. **Fake transfers inflate totals**: without transfers, moving 1,000 EGP from InstaPay to Vodafone Cash must be recorded as an expense and an income.
