# Complete App Transformation Report

Branch `feat/app-transformation`, started from `c6be81f` (main) on 2026-12-22.

Status marks: `[ ]` not started · `[~]` in progress · `[x]` completed ·
`[!]` blocked · `[-]` not applicable. To resume, read "Implementation tasks"
and "Remaining blockers"; everything marked `[x]` is committed.

## 1. Initial assessment

| Check on the unchanged code | Result |
|---|---|
| `flutter analyze` | 0 issues |
| `flutter test` | 365 passed, 0 failed |
| Debug APK build | Succeeded |
| Signed release APK of 2026-12-02 on the test emulator | Installed and used as the "before" version |

The app was already in good shape: layered code, exact money arithmetic,
encrypted storage, strict analysis and a green suite. The defects found were
mostly in **failure paths, time (day changes) and state kept between visits**,
which the existing tests did not exercise. A rewrite was not justified, so the
architecture, storage format, application ID and signing were left alone.

## 2. Existing architecture (kept)

- Flutter 3.47.9 / Dart 3.12, Material 3, Arabic first with full RTL, English.
- `presentation` (screens, widgets, Cubits) → `domain` (entities, use cases,
  repository contracts) → `data` (Hive CE boxes encrypted with AES, backup,
  import, export); `di` with `get_it`; `routing` with `go_router` (5 tabs).
- No backend, accounts, analytics, ads or network calls. Nothing in this work
  changes that.

## 3. Problems discovered and fixed

Severity: H = data loss, lock-out or wrong figures; M = misleading or broken
flow; L = polish.

| # | Sev. | Problem | Fix | Regression test |
|---|---|---|---|---|
| B-1 | H | Restore emptied a box before writing the new records; a crash in between lost the data. | `replace_box.dart` writes new records first, then deletes the old ones. | `replace_box_test` |
| B-2 | H | Locking the app rebuilt the whole tree, so a half-filled form was lost after switching apps. | The lock screen now covers the running app instead of replacing it. | app lock widget tests |
| B-3 | H | A split purchase whose deletion failed half way stayed half deleted and changed the totals. | Deleted parts are put back. | `transactions_cubit_test` |
| B-4 | H | Reports compared a running month with the whole previous month and divided by the full month, so early in a month spending always looked much lower. | Same days are compared; averages use the days so far (D-044). | `build_report_test` |
| B-5 | M | Undeclared placeholder order swapped values in Arabic: "page 4 of 1", report ranges ending before they start. | Placeholders declared in call order. | `placeholder_order_test` |
| B-6 | M | Errors raised while a sheet was open appeared in a snackbar behind it (transactions, budgets, bills, goals, debts, accounts, categories, reconcile). | `InlineError` inside each sheet; the form keeps its input. | history, budgets, plan tests |
| B-7 | M | Deleting a budget reported success even when it failed. | The result is checked; deletion can be undone. | `budgets_cubit_test` |
| B-8 | M | Home links to a Plan tab worked only on the first visit. | `PlanScreen` follows the requested tab and keeps the URL in step. | `plan_tabs_test` |
| B-9 | M | A failed bills load could not be retried. | `load()` subscribes again. | `bills_cubit_test` |
| B-10 | M | Something due today was shown as overdue. | Whole days are compared. | `shared_widgets_test`, `plan_screen_test` |
| B-11 | M | "Today", budgets and due dates stayed on yesterday when the app was reopened the next day. | `DayChangeBuilder` refreshes them. | `shared_widgets_test` |
| B-12 | M | "No transactions yet" flashed at people with history, because categories and transactions load separately. | Ready only when both have loaded. | `transactions_cubit_test` |
| B-13 | M | Report amounts and tooltips ignored "hide amounts". | All figures go through one formatter. | `reports_screen_test` |
| B-14 | M | Clearing report filters left the old values on screen; a deleted account crashed the dropdown. | Fields are keyed by their value; missing accounts fall back to "all". | `reports_screen_test` |
| B-15 | M | Typing `12.` in the amount filter lost the decimal point. | The text is no longer rewritten while typing. | `history_screen_test` |
| B-16 | M | Home was empty for someone who had debts or bills but no transactions. Found by a new test. | Home opens as soon as there is anything to show. | `plan_tabs_test` |
| B-17 | M | The trend chart drew days that had not come yet as days without spending. | It stops at today, or at the last planned transaction. | `build_report_test` |
| B-18 | L | Arabic mixed two digit styles on one card (`52%` next to `٢٬٨٩٠`). | One digit style for amounts, counts and percentages. | `placeholder_order_test` |
| B-19 | L | The minus sign was on the far side of the currency in lists and next to the number in totals. | Always next to the number. | Arabic goldens |
| B-20 | L | A credit limit was asked for on every kind of account. | Only for credit cards. | `account_editor_sheet_test` |
| B-21 | L | A batch write reloaded a list once per record. | Changes are coalesced. | `replace_box_test` |
| B-22 | L | The accessibility tests looked for icons that no longer exist and silently skipped two tabs. | They visit all six screens and fail if one is missing. | `accessibility_test` |

The next ones were found by using the release build on an emulator, screen by
screen, after all tests were green:

| # | Sev. | Problem | Fix | Regression test |
|---|---|---|---|---|
| B-23 | M | Sheets opened under the floating Add button, which covered "Delete transaction". | All 15 sheets open above the shell. | `sheets_over_navigation_test` (100 % and 200 % text) |
| B-24 | M | A category tapped in Reports opened the calendar if History had been left on it, so its transactions never showed. | History keeps its view in the route, like Plan. | `tab_navigation_test` |
| B-25 | M | System Back closed the app from every tab, even right after following a link from another tab. | Back returns to the previous tab; the app closes only from Home. | `tab_navigation_test` |
| B-26 | M | "Today" kept yesterday's spending when midnight passed with the app open (B-11 covered only reopening). | A timer refreshes the day at midnight. | `shared_widgets_test` |
| B-27 | M | A long category name overflowed the budget editor. Found by the B-23 test. | The field uses the available width. | `sheets_over_navigation_test` |
| B-28 | L | English view names broke inside a word ("Transaction/s") once a transfer existed. | Shorter names on one line. | `history_screen_test` |
| B-29 | L | Delete was the most prominent button in transaction details. | Edit is; Delete is outlined in the error colour. | – (seen in the build) |
| B-30 | L | White status bar icons on the light date range picker. | The picker's header colour is set. | – (seen in the build) |
| B-31 | L | English lists wrote "- EGP64" and totals "-EGP64". | One form everywhere. | `transaction_formatters_test`, goldens |
| B-32 | L | Five Arabic texts used the Latin app name. | They use مصروفي, as everywhere else. | – (seen in the build) |

## 4. Implementation tasks

- [x] Baseline, audit of code, data, security and lifecycle
- [x] Data safety and app lock (B-1, B-2, B-3)
- [x] Honest failures across every sheet and screen (B-6 to B-9)
- [x] Dates and day changes (B-10, B-11)
- [x] Home redesign
- [x] Activity: result totals, date presets, day totals, one lazy list
- [x] Reports redesign and corrected comparisons
- [x] Plan and Accounts: spacing, details, celebrations, option pickers
- [x] Sounds and haptics with settings
- [x] Motion: shimmer, counting totals, reduced-motion support
- [x] Arabic digits, signs and iOS permission texts
- [x] Regression tests
- [x] In-place upgrade from the previous release, checked on an emulator
- [x] Final verification (section 12)
- [!] Physical devices and an iOS run (section 13)

## 5. Features added

| Feature | Where |
|---|---|
| Interface sounds and haptics, each with its own switch | Settings |
| One-tap chips for the categories used most in the last 90 days | Add transaction |
| Totals of the filtered result; date shortcuts; net per day | Activity |
| Budgets closest to their limit; day, week and month switch | Home |
| Tap a category to see its transactions | Reports → Activity |
| Same-days comparison with the previous period | Reports |
| Copy last month's budgets into an empty month | Plan |
| Undo for a deleted budget | Plan |
| Celebration when a goal is reached or a debt is settled | Plan |

Each one works on real stored data and has loading, empty and failure states
where they apply.

## 6. Architecture and code changes

- One feedback entry point (`core/feedback`): widgets name what happened
  (`success`, `removal`, …) and the service decides the sound and haptic.
- One snackbar helper and one inline error widget replaced scattered copies.
- Large files split by responsibility: Settings, Activity filters, budget
  editor, transaction details, lock screen, Reports (3 parts).
- Pure functions for shared rules: `netTotals`, `frequentCategoryIds`,
  `datePresets`, `ReportFilter.previousRange`.
- 27 unused strings removed.
- 43 files added and 84 modified; `git diff --stat c6be81f...feat/app-transformation`
  lists them. Mostly `lib/presentation`, its tests, and small native parts
  (`UiSoundPlayer.kt`, `AppDelegate.swift`, iOS permission texts).
- No new packages. No storage schema change, so no migration was needed.

## 7. UI and UX

- **Home:** balance first, one period card instead of four similar cards,
  budgets at risk, insights, upcoming bills, debts, recent transactions that
  open their details.
- **Reports:** spending first with its comparison, then income and net; donut
  with at most six slices, a legend with percentages and an "Other" slice;
  trend with round axis steps. Chart colours were checked with a
  colour-blindness validator on both surfaces.
- **Consistency:** the same spacing between cards, one error style, one
  snackbar style, named icon and colour choices, whole date fields tappable.
- Long balances shrink to fit instead of wrapping.

## 8. Animation

Shimmer placeholders, totals that count to a new value, press feedback on the
Add button, and the existing page transitions. Everything uses Flutter's own
animation classes, controllers are disposed, and all of it stops when the
system asks for reduced motion. Screen readers get the final amount at once.

## 9. Sounds and haptics

- Four short sounds generated by `tool/generate_ui_sounds.py` (no licensed
  material): saved, deleted, error, goal reached. Choices and tabs use a light
  haptic only.
- Android plays them through `SoundPool` as interface sounds
  (`UiSoundPlayer.kt`); iOS through system sounds (`AppDelegate.swift`). They
  follow the system volume and never take audio focus.
- A failure to play is logged and never disturbs the action.

## 10. Performance

- Activity and account history build only visible rows.
- Budget progress is computed in one pass over the transactions instead of one
  pass per budget; batch writes trigger one reload.
- The 10,000-transaction timing guard passes (section 12).

## 11. Security and privacy

- "Hide amounts" now also covers charts, tooltips and screen-reader texts.
- The lock screen shows how long a lockout lasts; content behind it cannot be
  reached by touch, keyboard or screen reader.
- No new permissions, network access, secrets or identifiers.
- On start, `flutter_secure_storage` 10.3.4 logs "EncryptedSharedPreferences
  initialization failed. Falling back to custom ciphers". This is the package
  probing for its old format before using its current one; keys and data were
  read correctly after the upgrade. The package version is unchanged (D-018).

## 12. Final verification

Run on 2026-12-23, Windows 11, Flutter 3.47.9.

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed` (lib, test, integration_test, tool) | Clean |
| `flutter analyze --fatal-infos` | 0 issues |
| `flutter test` | 416 passed, 0 failed (365 before) |
| Coverage gate (80 %) | Domain 92.0 %, Cubits 85.6 % (measured in CI) |
| Integration tests on an Android 16 (API 36) emulator | 3 passed, 0 failed |
| Signed release build (`tool/build_release.ps1`) | AAB 66.2 MB and APK 69.4 MB built; the APK passed a smoke test from a fresh install |
| iOS build | Compiled only by CI; see the checks of pull request #10 |

**Used by hand on the emulator (release build):** installation over the
2026-12-02 release with balances, accounts and budgets preserved; every tab in
Arabic and English, light and dark; 200 % text; onboarding and tour; adding,
validating, deleting and undoing a transaction; app lock with a form open;
opening a report category and returning with Back; midnight passing with the
app open. No crash or Flutter error appeared in the device log.

**Measured on the emulator**

| Measurement | Result |
|---|---|
| 10,000 transactions (debug): Home / month report / insights / calendar | 10 / 17 / 4 / 7 ms |
| First read of 10,000 transactions / next reads | 326 / 4 ms |
| Memory in use (release, sample data) | 93 MB |
| Cold start, new against old code, 11 alternating starts each (profile) | median 7.5 s against 8.4 s: no measurable difference |

The emulator was slow and its start times varied from 4 to 10 s between runs,
so they are only good for comparing the two versions.

**Partly verified:** Android recorded the haptics and created the app's sound
player when a transaction was saved, but the emulator has no speaker or motor:
nobody has heard the sounds or felt the haptics yet.

**Not measured:** scrolling smoothness. Android's frame counter does not see
Flutter's frames, and an emulator's figures would not describe a phone.

**CI setup:** the Windows golden job failed before running any test because
GitHub's Windows image no longer has `unzip`. `flutter-action` v2.24.0 fixes
that and is now pinned.

## 13. Remaining blockers

| Blocker | Why | What is needed |
|---|---|---|
| `[!]` Physical devices | None was connected. | Try sounds, haptics, fingerprint or face unlock, notifications and scrolling on a real phone. |
| `[!]` Running on iOS | Needs a Mac or an iPhone. CI only compiles it. | Run it on a simulator or device, listen to the sounds, read the permission texts in both languages. |
| `[!]` Store release | Needs the owner's decisions and accounts (see `HUMAN_ACTIONS.md` and `production/FINAL_USER_ACTIONS_REQUIRED.md`). | Owner. Nothing was uploaded. |
| `[!]` New app name | Deferred by the owner; the name and application ID are unchanged. | Owner. |
