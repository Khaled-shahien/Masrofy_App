# Competitor Research and Product Opportunities

Research date: 2026-12-25. It adds to
`docs/product_evolution/PHASE_02_MARKET_RESEARCH.md` (2026-11-29).

**How to read it.** "Observed" means the statement was on the cited page on the
research date. Store pages are written by the vendors, so they show what is
claimed, not how well it works. No competitor app was installed or measured.
"Hypothesis" marks our own reasoning.

## 1. Observed

### Direct competitors, Arabic

| App | Observed on its store page |
|---|---|
| [Pocket Sense](https://f-droid.org/ar/packages/ace.software.pocketsense/) (Android, free, open source) | Offline; accounts and transfers that are not spending; budgets with alerts; recurring items; debts; **savings circles (جمعيات)**; CSV; encrypted backup; **home-screen widgets and shortcuts**; voice entry in English only; amounts hidden by default; Arabic interface with Latin digits. |
| [Masareefy](https://apps.apple.com/app/id6779322746) (iOS) | **Voice logging in Egyptian Arabic**, automatic logging from Apple Pay and bank texts, budgets, goals, insights. Its privacy label lists financial and contact data linked to the user. |
| [Masareef](https://apps.apple.com/app/id6778533443) (iOS) | **Budget from the salary with a weekly allowance**, wallets, Hijri calendar; daily reminder, passcode and export are paid. |
| [Areef](https://apps.apple.com/us/app/id6744869473) (iOS) | Offline, "Data Not Collected", daily reminder and widget; number of expenses limited without Pro. |
| [Masroofy](https://apps.apple.com/app/id6758221905) (iOS) | Same name as ours; ads and tracking identifiers; Zakat calculator; unlimited transactions are paid. |

### Leaders in the same field

| App | Observed |
|---|---|
| [PocketGuard](https://pocketguard.com/) | Built around "Leftover": what is safe to spend after bills, debt, savings and goals, and a forecast of what will be left at the end of the month. |
| [YNAB](https://www.ynab.com/features) | Targets, spending and net-worth reports, receipt photos, swipe-based review. |
| [Copilot Money](https://www.copilot.money/dispatch) | Running totals in the transaction list, splits marked with an icon that keep the original amount, cash flow, month and year in review ([review](https://www.thepennyhoarder.com/budgeting/budgeting-copilot-money-review/)). |
| [Cashew](https://github.com/jameskokoska/Cashew) (Flutter, open source) | Names assigned to categories automatically, which "popup when you add another transaction with a similar name"; upcoming, repeating, borrowed and lent entries; reminders; app links; customizable home. |
| Text entry apps such as [Monavo](https://apps.apple.com/app/id6760919542) and [Expense Chat Tracker](https://apps.apple.com/us/app/-/id6761528247) | One line such as "lunch 12" becomes amount, category and date. |

### Award-winning and other fields

| Source | Observed | Used here for |
|---|---|---|
| [Apple Design Awards 2026](https://www.apple.com/newsroom/2026/06/apple-reveals-winners-of-the-2026-apple-design-awards/) | Tide Guide won Visuals for charts with custom animation; Moonlitt won Interaction for being easy to learn; Guitar Wiz won Inclusivity for text size, contrast and not relying on colour. | One hero chart per screen; accessibility as a feature. |
| [Google's expressive design research](https://design.google/library/expressive-material-design-google-research) | 46 studies, more than 18,000 people. Key elements found up to four times faster when size, colour and containment mark the main action. Removing labels hurt usability, and banking is named as a field where the style may not suit. | One strong container per screen, labelled actions, calm motion. |
| [Google Play Best of 2025](https://blog.google/products/google-play/best-apps-games-2025/) | Focus Friend won Personal Growth. | Gentle encouragement rather than guilt. |
| Structured (planner; finalist for Inclusivity above) | Named as a finalist. | Hypothesis: a time line is easy to read, so upcoming money is shown as one. |

## 2. Comparison matrix

"●" observed on the page, "○" not mentioned there (it may still exist),
"n/a" not checked. Masrofy's column is the state **before** this work.

| Capability | Masrofy | Pocket Sense | Masareefy | Masareef | PocketGuard | YNAB | Cashew |
|---|---|---|---|---|---|---|---|
| Works fully offline, no account | ● | ● | ○ | ● | ○ | ○ | ○ |
| Encrypted at rest | ● | ● | ● | ○ | ○ | ○ | ○ |
| Safe to spend | ○ | ○ | ○ | ● (weekly allowance) | ● | ○ | ○ |
| Month-end forecast | ○ | ○ | ○ | ○ | ● | ○ | ○ |
| Entry from one line of text | ○ | ● (voice, English) | ● (voice, Arabic) | ○ | ○ | ○ | ○ |
| Category learned from the name | ○ | ○ | ○ | ○ | ○ | ○ | ● |
| Money circles (جمعيات) | ○ | ● | ○ | ○ | ○ | ○ | ○ |
| Widget or launcher shortcuts | ○ | ● | ○ | ○ | ● | ○ | ○ |
| Daily reminder | ○ | ○ | ○ | ● (paid) | ○ | ○ | ○ |
| Month in review | ○ | ○ | ○ | ● (monthly stats) | ○ | ○ | ○ |
| Split purchase | ● | ○ | ○ | ○ | ○ | n/a | ○ |
| Debts between people | ● | ● | ○ | ○ | ○ | ○ | ● |

## 3. Conclusions

1. Offline privacy is no longer unique in Arabic; Pocket Sense has it too. The
   difference has to come from **answers** and **ease**, not from the list of
   features.
2. No Arabic app found combines text entry with full privacy: the one with
   Arabic voice sends clips for analysis. Parsing on the phone closes that gap,
   and the keyboard's own dictation gives voice entry without a microphone
   permission.
3. "Safe to spend" is what PocketGuard sells. With cash, wallets and known
   bills Masrofy can compute it without a bank connection.

## 4. Prioritized opportunities

| ID | Feature | Inspired by | Problem and value | Adaptation for Masrofy | Complexity and needs | Priority |
|---|---|---|---|---|---|---|
| F-1 | Safe to spend | PocketGuard, Masareef | "Can I afford this today?" A balance does not know about the rent due on Sunday. | Money in spendable accounts minus unpaid bills until the next income or month end, per day. Explained line by line. | Medium; pure function, no storage | P1 |
| F-2 | Cash forecast | PocketGuard, Copilot | See a shortage before it happens. | Time line of coming bills and income with the balance after each. | Medium; same function | P1 |
| F-3 | Write it in one line | Monavo, Masareefy | Forms are slow in a shop. | «قهوة ٥٠ كاش امبارح» parsed on the phone; the form shows the result to check before saving. | Medium; pure parser | P1 |
| F-4 | Learned categories and repeats | Cashew | Typing the same coffee daily. | The category follows the note from the user's own history; frequent entries become one-tap chips. | Low; no storage | P1 |
| F-5 | Backup reminder | – (T-1) | One lost phone, all data gone. | Last backup date in Settings; a dismissible card on Home when it is old. | Low; device setting | P1 |
| F-6 | Month in review | Copilot | Numbers without a story are forgotten. | A short, private recap of a finished month. | Medium; pure function | P2 |
| F-7 | Money circles (الجمعية) | Pocket Sense | A common way to save in Egypt that no field in the app describes correctly: it is neither spending nor a normal debt. | Turns, my turn, paid and received, with correct account balances. | High; new record type, migration, backup format | P2 |
| F-8 | Split purchase as one row | Copilot | Four rows for one receipt. | One row that opens the parts. | Medium | P2 |
| F-9 | Launcher shortcuts and widget | Pocket Sense, PocketGuard | Opening the app is the slowest step. | Buttons only: no amounts on the home screen. | Medium; native Android | P2 |
| F-10 | Daily reminder | Masareef, Areef | Forgotten entries make every total wrong. | One quiet reminder, skipped when something was entered that day. | Low; existing scheduler | P2 |
| F-11 | Money over time | YNAB | Am I better off than in June? | Monthly balance line from existing records. | Medium | P2 |

### Considered and not planned

| Idea | Reason |
|---|---|
| Reading bank texts, bank connections | Needs access to messages or a server; against the app's promise. |
| Cloud assistant | Would send financial data away. |
| Cloud sync, shared wallets | Needs a backend and running costs; listed for the owner in `PENDING_USER_DECISIONS.md`. |
| Colours taken from the wallpaper | Income, expense and warning colours carry meaning and their contrast is tested; arbitrary palettes would weaken both. |
| Month that starts on payday | Useful, but it changes budgets, reports and insights together. Listed for the owner. F-1 already counts up to the next income. |

## 5. Hypotheses to check with real users

- People will trust "safe to spend" only if every subtraction is visible.
- One line of text is faster than the form for people who know what they want;
  others will ignore it, so it must not get in the way.
- One reminder per day is welcome only when it stays silent on days with entries.
