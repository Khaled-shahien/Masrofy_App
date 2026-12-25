# Development Progress

What was done for each task of `MASTER_EVOLUTION_ROADMAP.md`. Reasons and rules
are in `FEATURE_SPECIFICATIONS.md`, `UI_UX_AUDIT_AND_REDESIGN.md` and
`docs/DECISIONS.md`; test totals are in `TESTING_AND_QUALITY_REPORT.md`.

## Stage A: design system and screens (`6e9253e`)

| ID | What changed | Main files | Tests | Limits |
|---|---|---|---|---|
| A-1 | Hand-tuned palettes, bundled fonts, one type scale, borderless surfaces | `core/theme/*` | `hero_contrast_test`, contrast tests in both themes | – |
| A-2 | Hero card, grouped rows, section header, badge, progress, segmented control, quick action | `widgets/layout/*` | goldens, `shared_widgets_test` | – |
| A-3 | Title per tab, shrinking Add button | `shell/main_shell.dart` | `tab_navigation_test`, `guided_tour_test` | – |
| A-4 | Balance, safe to spend, month, details | `screens/dashboard/*` | dashboard and app tests | – |
| A-5 | One-line entry, category grid, folded details | `widgets/transactions/add_transaction_sheet.dart` and parts | sheet and category tests | File is still long (T-5) |
| A-6 | Clean rows, swipe to delete with undo, filters in a sheet | `screens/history/*` | `history_screen_test` | – |
| A-7 | One list, total on top | `screens/accounts/*` | app tests | – |
| A-8 | One progress line per item | `screens/budgets`, `screens/plan` | `budgets_screen_test`, `plan_screen_test`, `plan_tabs_test` | – |
| A-9 | Result first, filters in a sheet | `screens/reports/*` | `reports_screen_test` | – |
| A-10 | Titled groups | `screens/settings/*` | `settings_screen_test` | – |
| A-11 | A picture of the app on each page | `screens/onboarding/*` | onboarding tests | – |

All screens were looked at as images in Arabic light and English dark.

## Stage B: features

| ID | Commit | Main files | Tests |
|---|---|---|---|
| B-1 Safe to spend, money ahead | `3c6542a`, `6e9253e` | `usecases/outlook`, `screens/outlook`, `dashboard_outlook_card.dart` | `spending_outlook_test` |
| B-2 One-line entry, learned categories, repeats | `6a33088`, `6e9253e` | `quick_entry.dart`, `core/text/fold_text.dart` | `quick_entry_test`, `fold_text_test` |
| B-3 Backup reminder | `ac9a62a` | `backup_history_store.dart`, `unsaved_entries.dart`, `dashboard_backup_card.dart` | `unsaved_entries_test`, `backup_history_store_test`, `dashboard_backup_card_test`, controller tests |
| B-4 Daily reminder | `b0ba230` | `daily_reminder_planner.dart`, `bill_reminder_sync.dart` | `daily_reminder_test`, `bill_reminder_settings_card_test` |
| B-5 Month in review | `5de77c1` | `month_review.dart`, `screens/review` | `month_review_test`, `month_review_screen_test` |
| B-6 Split as one row | `5de77c1` | `transaction_row.dart`, `transaction_list_tile.dart` | `transaction_row_test`, `history_screen_test` |
| B-7 Launcher shortcuts and widget | `b0ba230` | `core/launcher`, `presentation/quick_add`, Kotlin `QuickAdd*`, widget resources | `launcher_quick_add_test`, `quick_add_requests_test`, emulator run |
| B-8 Money circles | `cd93074` | `entities/debt.dart`, `usecases/debts`, `circle_sheets.dart` | `money_circle_test`, `circle_test`, backup and reminder tests |
| B-9 Money over time | `5de77c1` | `balance_history.dart`, `balance_history_card.dart` | `balance_history_test`, widget test |

## Stage C: quality

| ID | Commit | Result |
|---|---|---|
| C-1 | `7e76eaa` | 600,000 rounds for new backups; old files open |
| C-2 | `6e9253e`, `7e76eaa` | Themes are built once; load errors of reports, budgets and categories are logged. Two `BudgetsCubit`s are kept on purpose, see `ARCHITECTURE_DECISIONS.md` |
| C-3 | – | No new package, no upgrade forced; 166 locked packages checked for advisories |
| C-4 | `3fb0b86` | `PERFORMANCE_OPTIMIZATION_REPORT.md` |
| C-5 | `7f748a7`, `2513ad6`, `d911805` | `TESTING_AND_QUALITY_REPORT.md`; four defects found on the emulator and fixed |
| C-6 | – | The reports in this folder |

## Problems met on the way

- **Settings test could not reach the licenses row.** The list grew, and one
  500-pixel drag jumped past its end before the lazy list knew its length. The
  row was always reachable for a person. The test now scrolls in smaller steps;
  its checks are unchanged.
- **A split shown as separate parts in a test.** The old expectation described the
  old behaviour. The new one is stricter: one row, both categories, full amount.
- **The release script stopped on a lint** in a test file. It was fixed and the
  whole gate was run again.
- **Four defects that only a device showed.** They are listed in
  `TESTING_AND_QUALITY_REPORT.md`, section 5.
