# Phase 2 — Market Research

Research date: 2026-11-29. Web sources are listed at the end. Competitor notes combine public reviews with general product knowledge of each app; they describe patterns, not exact current feature lists.

## 1. Egyptian payment landscape

| Rail | Facts (dated) | Product implication |
|---|---|---|
| Telecom mobile wallets | NTRA H1 2026: transactions +62 % YoY to 2.22 bn. Share of active wallets: **Vodafone Cash ≈ 57 %, e& Cash ≈ 24 %, Orange Cash ≈ 17 %, WE Pay ≈ 2 %**. Vodafone Cash ≈ 77 % of transaction value. | Presets for all four, ordered by share. WE Pay is still live, so it stays as a preset. |
| InstaPay (IPN, CBE) | CBE instant-payment rail since 2022; the main cash-in route to wallets (NTRA: ~65 % of wallet inflows come from InstaPay transfers from bank accounts). 2026: transfers between a user's own accounts inside the app; PAPSS integration announced Sept 2026. | InstaPay is a **rail, not a store of money**. Money lives in the linked bank account. Masroofy models it as a tracked account (users think of "my InstaPay balance") and supports transfers to wallets. |
| Banks, Meeza debit/prepaid cards | Meeza is the national card scheme. | Bank account and card account types; Meeza is a preset label, not a separate balance. |
| Cash | Still dominant for daily spending. | Cash account first, created by default. |
| Credit cards & installments | Common for electronics and appliances (bank installments, BNPL apps such as valU, Sympl). | Credit-card account type shows debt (negative balance), never as available cash. Installments are modeled as recurring payments. |
| Informal lending (friends, family, "gam'iya") | Very common. | People-based debts are a P1 feature in Egypt, not P2. |

### Integration reality

| Category | Status |
|---|---|
| Manual tracking | ✅ Implemented. |
| User-assisted import (CSV export from a bank portal) | 🟡 Possible; bank formats are not standardized → generic CSV with column mapping (roadmap). |
| Official integrations | ❌ **No public third-party API** found for InstaPay, Vodafone Cash, e& Cash, Orange Cash or WE Pay. CBE has open-banking regulation (2021) but no public developer onboarding was found. |
| Future | 🔮 Open banking APIs if CBE opens third-party access. Not promised in the UI. |

Masroofy will **never** ask for wallet PINs, OTPs, card numbers, CVVs or bank passwords, never read SMS messages, and never initiate payments.

## 2. Competitor patterns

| App | What users value | Friction | Takeaway for Masroofy |
|---|---|---|---|
| Monefy | One-tap entry from a category wheel; instant feedback. | Shallow accounts/reports. | Entry in < 5 s: amount first, category grid, sensible defaults. |
| Wallet (BudgetBakers) | Multiple accounts, transfers, planned payments, goals. | Bank sync is region-limited; UI dense. | Accounts + transfers + planned payments, but a calmer UI. |
| Money Manager (Realbyte) | Accounts incl. cards, transfers, calendar view, detailed stats. | Dated visuals. | Calendar of activity; card accounts as liabilities. |
| Spendee | Polished visuals, shared wallets. | Paywalls on basics. | Visual polish without paywalling core features. |
| YNAB | Envelope method, goals, strong mental model. | Steep learning curve, manual rigor. | Avoid forcing a method; offer simple monthly budgets. |
| Actual Budget | Local-first, privacy, import. | Desktop-oriented. | Local-first and private is a selling point. |

## 3. Egyptian user needs ranked

1. Total money now, split cash / wallets / bank.
2. Quick logging of cash spending.
3. Moving money between InstaPay/bank and wallets without distorting spending.
4. Who owes me / whom I owe.
5. Monthly bills (electricity, internet, mobile packages, rent, installments) and their due dates.
6. Monthly budget per category.
7. Saving for a goal (phone, wedding, emergency fund).

## Sources
- [Zawya — Egypt's mobile wallet boom in H1 2026](https://www.zawya.com/en/business/technology-telecom/egypts-mobile-wallet-boom-in-h1-2026-560496)
- [Arab Finance — Mobile wallet transactions rise 62 % in H1 2026](https://arabfinance.com/en/news/newdetails/egypt-mobile-wallet-transactions-rise-62-percent-in-h1-2026)
- [NTRA — Q2 2025 mobile wallet usage report](https://www.tra.gov.eg/en/ntra-issues-q2-2025-report-on-the-usage-indicators-of-mobile-wallets-operated-by-telecom-companies/)
- [Open Banking Tracker — Egypt](https://openbankingtracker.com/regulation/egypt-open-banking)
- [Enterprise — InstaPay to connect with PAPSS (Sept 2026)](https://enterpriseam.com/egypt/2026/09/23/instapay-to-connect-with-pan-african-payment-system-as-six-egyptian-banks-apply-for-integration/)
- [Al-Ain — InstaPay new transfer service](https://al-ain.com/article/instapay-launches-new-service-boost-copy-speed)
- [NerdWallet — Best budget apps 2026](https://www.nerdwallet.com/article/finance/best-budget-apps)
