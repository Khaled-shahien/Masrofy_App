# Feature Specifications

What was built in Stage B, one section per feature. The ideas and the evidence
behind them are in `COMPETITOR_RESEARCH_AND_PRODUCT_OPPORTUNITIES.md`; the rules
that other work must respect are in `docs/DECISIONS.md` (D-045 to D-053).

Nothing here uses the network, and no feature adds a permission.

## F-1, F-2: Safe to spend and money ahead

- **Problem.** A balance does not know about the rent due on Sunday.
- **Value.** One number for "can I afford this today?", and a warning before a
  shortage instead of after it.
- **Journey.** Home card → page with the number, how it was worked out line by
  line, and the next 30 days with the balance after each bill or income.
- **Logic.** `buildSpendingOutlook` (pure). Spendable accounts minus unpaid
  bills up to the last day, shared over the days left. Overdue bills count as
  due today. Bills are never counted as everyday spending.
- **Storage.** None. **Privacy.** Follows hidden amounts.
- **Edge cases.** No spendable account: no card. Bills need everything: zero
  and an explanation. Fewer than 7 days of records: no forecast.
- **Accepted when** each subtraction is visible, paying a bill does not change
  the daily number, and spending 50 today lowers "left today" by 50.

## F-3, F-4: Write it in one line, learned categories, repeats

- **Problem.** The form needs several choices while standing in a shop.
- **Journey.** Add → type «قهوة ٤٥ كاش امبارح» → amount, account, day, category
  and note fill in below → check → save. Frequent entries of the chosen type
  (expense or income) are one-tap chips.
- **Logic.** `parseQuickEntry` reads Arabic and English words, both digit
  sets, day words and the user's own account and category names. The category
  comes from the last entry with the same note.
- **Storage.** None: it learns from existing transactions.
- **Edge cases.** Two numbers: the one with a currency word wins, else the
  larger. Unknown words stay in the note. Nothing is saved without the form.
- **Accepted when** the same line always gives the same result and a line that
  is not understood never blocks the form.

## F-5: Backup reminder

- **Problem.** The phone holds the only copy.
- **Journey.** Settings shows the date of the last backup. Home shows a card
  with the number of entries that exist only on this phone, "Back up now" and
  "Later".
- **Logic.** At least 10 unsaved entries, and 30 days since the last backup or
  7 days since the first entry. "Later" hides the card for 14 days.
- **Storage.** Two device settings, not in the backup (D-047).
- **Accepted when** a cancelled save does not count as a backup, and a failure
  to write the date never fails the backup.

## F-6: Month in review

- **Journey.** A tile on Home during the first 7 days of a month, and always in
  Reports → a page for each finished month.
- **Content.** Spent, kept from income, three top categories, biggest purchase,
  most expensive day, days without spending, what rose and what fell most.
- **Logic.** `buildMonthReview` (pure), at least 5 entries in the month.
- **Accepted when** the figures equal those of Reports for the same month.

## F-7: Money circles (الجمعية)

- **Problem.** A common way to save in Egypt. As an expense it inflates
  spending; as income the pot looks like a salary.
- **Journey.** Plan → Debts → Add money circle: amount, number of turns, my
  turn, first date, weekly or monthly, turns already paid → a card with
  progress and the next turn → details with every turn, "Record turn 5" and
  "I collected the pot".
- **Logic.** Stored as a debt with terms (D-050). Before the pot it holds the
  user's money, afterwards the user owes it the remaining turns. Payments and
  the pot have fixed amounts and a fixed count, so a second tap cannot record
  one too many.
- **Connected to** account balances, net position, money over time, safe to
  spend, calendar, reminders and backup.
- **Storage.** An optional field in the existing record. No migration.
- **Edge cases.** Joining a running circle records past turns without touching
  balances. Swapping turns is an edit. The 31st stays the last day of shorter
  months. Damaged terms are refused, not guessed.
- **Accepted when** a finished circle leaves every balance where it started and
  no report shows spending or income from it.

## F-8: Split purchase as one row

- One receipt shows as one row with the full amount and all its categories in
  Activity, the calendar and Home. Opening it shows the parts.
- Storage, budgets and reports still use the parts (D-052).
- With a category filter only the matching parts are added up, so the row always
  matches the total above the list.

## F-9: Launcher shortcuts and widget (Android)

- Long press on the icon: "Add expense", "Add income". A widget with the same
  two buttons. Both open the Add sheet, after the app lock if it is on.
- No amounts on the home screen (D-049).
- Every way in (shortcut, widget, reminder, button) goes through
  `QuickAddRequests`, so two sheets never open on top of each other.
- **Not done:** iOS (needs a Mac to build and test).

## F-10: Daily reminder

- Off by default. A choice of five hours. Silent on days that already have an
  entry. Planned for 7 days, refilled on opening the app (D-048).
- Tapping it opens the Add sheet. The text holds no financial data.

## F-11: Money over time

- A line on Accounts with the net position at the end of each month, up to 12
  months, worked out from existing records. The last point is today's total.
- Hidden with fewer than two months, and when amounts are hidden the axis and
  the text are masked too.
