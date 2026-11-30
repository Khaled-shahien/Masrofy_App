# Masroofy — Master Roadmap (source of truth)

**Vision:** a private, offline-first, Arabic-first money companion for Egypt that answers "how much do I have, where is it, where did it go, and what is coming" in seconds.

**Resume rule:** read this file, then the `PHASE_03_*` docs. Do not redo `[x]` tasks. Status: `[ ]` not started · `[-]` in progress · `[x]` done · `[!]` blocked.

Baseline (2026-11-29, before any change): `flutter analyze` 0 issues · `flutter test` 187/187 passed.

## Phases
- [x] Phase 0 — Skills & tooling (`PHASE_00_SKILLS_AND_TOOLING.md`)
- [x] Phase 1 — Audit (`PHASE_01_*.md`)
- [x] Phase 2 — Research & strategy (`PHASE_02_*.md`)
- [x] Phase 3 — Architecture & plan (`PHASE_03_*.md`)
- [x] Phase 4/5 — Implementation with per-task validation
- [x] Phase 6 — Final audit & reports (`FINAL_*.md`)

## Tasks (P0 → P2)

| # | Pri | Task | Status | Validation | Result |
|---|---|---|---|---|---|
| T1 | P0 | Generic RecordStore | [x] | data tests | `RecordStore<T>` + Hive/in-memory impls; covered via backup and cubit tests |
| T2 | P0 | Account domain, presets, balance calculator | [x] | unit tests | `account_balances_test` (balances, card debt, archived, exclusion) |
| T3 | P0 | wallet → accountId refactor | [x] | model tests | Legacy `wallet`/`defaultWallet` decoded to account IDs; unknown values still quarantined |
| T4 | P0 | Schema v5 migration + seeding | [x] | migration tests | `accounts-v5` migration test: identical balances, idempotent rerun, legacy box kept |
| T5 | P0 | Transfers & adjustments | [x] | invariant tests | `AccountService` tests: same/archived accounts rejected, reconcile signed diff, delete-in-use blocked |
| T6 | P0 | Backup v3 | [x] | backup tests | v3 round-trip, v1/v2 → accounts, unknown-account validation, rollback |
| T7 | P0 | Accounts UI (tab, editor, details, transfer, reconcile) | [x] | cubit/widget tests | `AccountsCubit` tests; Transfer mode in the add sheet |
| T8 | P0 | Navigation restructure | [x] | shell tests | Home · Activity · Accounts · Plan · Reports; Settings in the app bar; a11y suite passes on every tab |
| T9 | P1 | Dashboard balances | [x] | a11y + widget tests | Total balance card with account chips (wraps at 200 % text), card debt line |
| T10 | P1 | Debts | [x] | service + widget tests | People-based debts, partial repayments, optional account, never income/expense |
| T11 | P1 | Savings goals | [x] | service + widget tests | Virtual goals, contributions/withdrawals, monthly need |
| T12 | P1 | Bills & recurring | [x] | schedule + service tests | Weekly/monthly/yearly, installments (count), skip, pause, idempotent mark-paid |
| T13 | P1 | Transaction search | [x] | filter tests | Search now matches localized (Arabic) category names and account names, not only stored English names; Activity tab gains a Transfers & adjustments view with edit/delete-undo |
| T14 | P1 | Dashboard upcoming bills & debts | [x] | a11y suite | Due-within-7-days bills and debt totals on Home |
| T15 | — | Final audit & reports | [x] | full suite | Fixed F-1 (dangling account refs broke restore) and F-2 (v3→v5 upgrade lost wallets); 4 final reports written |

## Deferred (decision recorded)
| Item | Why |
|---|---|
| Bank/wallet integrations | No official public API exists (market research). |

## Decisions log (new)
- D-026 Legacy wallets map to deterministic accounts `acc_cash`, `acc_instapay`, `acc_vodafone_cash`; legacy "person transfer" expenses stay expenses (history is not reinterpreted).
- D-027 Stay on Hive CE.
- D-028 Non-income/expense money movements are separate entities (correctness by construction).
- D-029 Goals are virtual; contributions never change account balances.
- D-030 Bills never auto-record; "Mark paid" creates a transaction with a deterministic ID (idempotent).
- D-031 Bill reminders: `flutter_local_notifications` behind a `NotificationGateway` port (one importing file), inexact Doze-safe alarms only (no exact-alarm permissions), wall-clock times resolved in `tz.local`, ≤ 50 pending, one reconcile entrypoint (`BillReminderSync`) run on start, resume and debounced data/settings changes. Off by default; permission asked only when enabled. No amounts in notifications; bill names hidden when app lock or hide-amounts is on; Android lock-screen visibility private. Preferences are device-local (not in backups).
- D-033 CSV import: in-house RFC 4180 parser (no package), UTF-8 only, ≤ 2 MB and ≤ 5,000 rows. The user maps columns (date + format, signed / money-out-and-in / all-expenses / all-income amounts, optional note and category) and picks one target account; the preview is pure and nothing is written until confirmation, then in one batch (`saveTransactions` → Hive `putAll`). IDs are `csv_<sha256(file)[0:16]>_<line>`, so re-importing a file never duplicates or overwrites edited rows; rows matching a saved transaction (type, day, amount, account — counted one for one) are skipped as duplicates. Unknown categories fall back to "Other". Ambiguous formats (three decimals, `1.250,50`) are rejected per row, never guessed.
- D-034 Calendar view lives in the Activity tab (List · Calendar · Transfers). The month grid is pure (`buildMonthCalendar`), weeks follow D-011 (Saturday in Arabic, Monday in English — corrected during N5.3; it first shipped Saturday-only), totals cover the month only, and bill dues come from `RecurrenceSchedule` with the same deterministic-ID rule for "paid" (D-030); paused rules show history but nothing to pay. Day cells use shape as well as colour (filled dot = money out, ring = money in, bill glyph, red when overdue) and announce date, totals and dues to screen readers; amounts follow "hide amounts".
- D-035 Refunds are expenses with `isRefund` (not a third type): they keep the expense category, lower that category's and the period's spending, add to the account, and are never income. Spending per budget period is floored at zero. Stored as an optional `isRefund: true` key, so existing records and backups are unchanged; `isRefund` on an income record is rejected. Excel shows the type as "Refund" with the amount unsigned, like every other row.
- D-036 Budget periods: `BudgetCadence` monthly (unchanged, one record per month) · weekly (repeats every week from the stored week start, weeks per D-011) · custom (one inclusive range, ≤ 366 days). Weekly/custom keep `month/year` = their start month so older readers still parse them; new keys `cadence`, `startDate`, `endDate` (yyyy-mm-dd) are written only for those kinds. One active limit per category and kind (same month · any weekly · overlapping ranges). Weekly budgets in a past/future month show the week nearest to it.
- D-037 Receipt photos: one optional photo per transaction (`receiptId`). Stored outside Hive as encrypted files (AES-256-GCM, random 256-bit key in the keystore, receipt ID as AAD, atomic write) in the app support folder. Not in backups: JSON backups are capped at 10 MB and photos would exceed it; users are told in the backup dialog and privacy policy, and a restored transaction whose photo is absent says so. Orphans (deleted/replaced) are removed at the next start, after the delete-undo window. Duplicates and refunds do not copy the photo. Picker downscales to 1600 px and omits full metadata; no camera/storage permission is declared on Android (system pickers); iOS has camera and photo-library usage strings.
- D-039 Android toolchain upgraded to Flutter's template versions: Gradle 9.3.1, AGP 9.1.0, Kotlin 2.4.0 (app uses the `kotlin { compilerOptions }` DSL; `android.builtInKotlin`/`newDsl` stay false as in the template). `kotlin.incremental=false`: Kotlin's incremental caches fail when the pub cache (C:) and the build folder (E:) are on different Windows drives. `flutter_native_splash` removed from dev dependencies (its Android plugin targets compileSdk 31, which AGP 9 rejects, and newer versions conflict with `excel`); the generated splash assets stay and the pubspec explains how to regenerate. Remaining warning: `cryptography_flutter` and `file_picker` still apply the Kotlin Gradle Plugin — an upstream change. Release APK builds (70.1 MB); merged permissions unchanged; 297/297 tests pass.
- D-038 Budget alerts: off by default; two levels (80 % — the budget card's "approaching" rule — and exceeded), at most one alert per level per budget window, an "exceeded" jump also marks "nearly used". Immediate, not scheduled (spending is entered in the app), shown with `show()` so the bill reconcile, which only touches pending IDs, never cancels them. Enabling records the current state first, so existing overspending does not send a burst. Text never has amounts; the category is named only when neither app lock nor hide-amounts is on. Settings and sent keys are device-local (not in backups).
- D-040 Spending insights are computed on the fly (nothing stored): month comparisons are like for like (1st→today vs the same days last month, clamped to its length), wait until day 3, need a 100 EGP category / 200 EGP total baseline and a 30 % / 15 % change; refunds lower spending; percentages are whole numbers from exact integer math. Priority: category up, pace up, top category this week, category down, pace down, no-spend days (counted only since the first record). Direction is shown by icon shape as well as colour; amounts follow "hide amounts".
- D-041 Sample data: every record's ID starts with `demo_`; offered only while there are no transactions (it never mixes into real reports); built relative to today in the app language (two accounts, two months of activity with a refund and a transfer, a monthly and a weekly budget, a bill due in 3 days, a goal, a debt). Removal deletes `demo_` records plus payments recorded for the sample bill; a sample account the user has since used is kept and reported. A banner stays on Home while sample data exists.
- D-042 Guided tour: in-house overlay (no package) over the main screen after onboarding, once per device (seen flag is device-local; existing users see it once after updating, which introduces the new features); replay from Settings. Steps whose control is not on screen use a fallback (the navigation rail on wide layouts) or are skipped. Tapping the dimmed area only advances — the tour never triggers app actions. The card is a semantics route with a live-region title, text scrolls while buttons stay visible, motion is off when the system asks for reduced motion. While building it, empty states were found to overflow at 200 % text and now scroll.
- D-043 Split purchases are stored as ordinary expense transactions sharing `splitGroupId` (IDs `<group>_p<n>`), not as nested lines: totals, budgets, reports, calendar, CSV/Excel export and backups need no special case. Saving writes all parts in one batch and then deletes parts that no longer exist. Only expenses split; a split part cannot be a refund (rejected on read). Lists show each part with a split marker; editing any part opens the whole purchase; delete and undo cover every part. Duplicating or refunding a part creates a single, unsplit transaction.
- D-032 Encrypted backups (resolves D-009): optional but offered first on export. PBKDF2-HMAC-SHA256 (310,000 iterations, 16-byte salt) + AES-256-GCM (96-bit nonce); all header fields authenticated as AAD; iterations stored per file (bounded 1,000–5,000,000 on open). Libraries: `cryptography` + `cryptography_flutter` (native PBKDF2/AES on Android; iOS derives keys in a background isolate). Plain exports still show the unencrypted warning; old plain backups restore unchanged. The password is never stored — a forgotten password means the backup cannot be restored.

## Completed log
- 2026-11-29 · T1–T7 · `flutter analyze` 0 issues · `flutter test` 208/208 passed (baseline 187).

- 2026-11-29 · T8–T12, T14 · `flutter analyze` 0 issues · `flutter test` 220/220 passed.

- 2026-11-29 · T13 + transfers in Activity · analyze 0 issues · 221/221 passed.

- 2026-11-29 · T15 · analyze 0 issues · 223/223 passed · coverage 67.0 % · release APK built.

## Milestone N1 — Bill reminders
| # | Task | Status | Validation |
|---|---|---|---|
| N1.1 | Pure planner (next 3 open occurrences per bill, budget 50, DST-safe wall clock, deterministic IDs) | [x] | `bill_reminders_test` |
| N1.2 | Reconcile entrypoint + coordinator (start, resume, debounced changes) | [x] | idempotent / pay / edit / disable / restore tests |
| N1.3 | FLN adapter, Android receivers + permissions, iOS delegate | [x] | release APK built (64.0 MB); merged manifest has the receivers, no exact-alarm permission; iOS via CI. FLN pinned to 22.3.x: 23.x needs compileSdk 37 + newer AGP (D-025) |
| N1.4 | Settings: toggle (asks permission), days before, hour, privacy note | [x] | widget tests |
| N1.5 | Device verification (reboot, Doze, OEM battery killers, iOS) | [!] | owner: real devices only |

- 2026-11-29 · N1 · analyze 0 issues · 237/237 passed.

## Milestone N2 — Encrypted backups
| # | Task | Status | Validation |
|---|---|---|---|
| N2.1 | Envelope: PBKDF2 + AES-256-GCM, authenticated header, bounds | [x] | `backup_encryption_test` (round-trip, wrong password, tampering, header downgrade, malformed) |
| N2.2 | Service/controller: build with passphrase, detect, restore, typed failures | [x] | backup service test (required / wrong / correct, no writes on failure) |
| N2.3 | UI: protect dialog on export (min 8, confirm, forget warning), plain path keeps warning, password prompt with retry on restore | [x] | dialog widget tests |
| N2.4 | Key-derivation time on real phones (Android native, iOS isolate) | [!] | owner: real devices |

## Milestone N3 — CSV import
| # | Task | Status | Validation |
|---|---|---|---|
| N3.1 | Parser: quotes, escapes, multi-line cells, BOM, `,`/`;`/tab detection, size/row limits | [x] | `csv_import_test` (CsvTable group) |
| N3.2 | Cell parsing: exact amounts (currency text, Arabic digits, `(100)`, `100-`), dates in 3 orders with impossible days rejected | [x] | `csv_import_test` (cell parsing) |
| N3.3 | Mapping suggestion (English/Arabic headers, debit/credit, no-header files) + pure preview with duplicates and per-row issues | [x] | `csv_import_test` (suggest + preview) |
| N3.4 | Batch write; watch streams coalesce a burst of key events into one reload | [x] | full suite |
| N3.5 | Settings → Import transactions (CSV): mapping, account, counts, preview (first 100 rows), confirm | [x] | `csv_import_screen_test` (import, re-import adds nothing, cancel, unreadable) |
| N3.6 | Try real bank/wallet exports (CIB, NBE, Banque Misr, InstaPay/wallet statements) | [!] | owner: real files only — formats were not available here |

- 2026-11-29 · N3 · analyze 0 issues · 266/266 passed.

## Milestone N4 — Calendar view
| # | Task | Status | Validation |
|---|---|---|---|
| N4.1 | Pure month model: Saturday-first weeks, exact daily/monthly totals, bill dues (clamped month-end, paid/skipped/overdue/due, paused), DST-safe | [x] | `month_calendar_test` |
| N4.2 | Activity tab: List · Calendar · Transfers; month navigation, totals card, day grid, day details (bills link to Plan → Bills, transactions open details) | [x] | `activity_calendar_test` (navigation, details, semantics, tap targets, 200 % Arabic) |
| N4.3 | Calendar included in the app-wide a11y suite (both languages and themes, 200 % text) | [x] | `accessibility_test` |

- 2026-11-29 · N4 · analyze 0 issues · 275/275 passed.

## Milestone N5 — Refunds, duplicate, budget periods, receipts (owner asked for all three)
| # | Task | Status | Validation |
|---|---|---|---|
| N5.1 | Refund flag on expenses; one set of effect helpers (`balanceEffect`, `expenseEffect`, `incomeEffect`) used by reports, dashboard, balances, budgets, calendar; charts clamp negative spending to 0 | [x] | `refund_test` (effects, codec, report, dashboard, balance, budget floor) |
| N5.2 | Duplicate and "Record a refund" from transaction details (new ID, dated today, bill link not copied); edit keeps the bill link | [x] | `history_screen_test` (duplicate, refund) |
| N5.3 | Weekly (repeating, from a start week) and custom-range budgets beside monthly ones; spending counted per window; one active limit per category and kind; month summary adds monthly budgets only | [x] | `budget_periods_test` (windows, months shown, progress, storage, conflicts), `budgets_screen_test` (weekly create, custom needs dates) |
| N5.4 | One receipt photo per transaction (camera or gallery via `image_picker`, ≤ 1600 px JPEG); AES-256-GCM per file with a keystore-held key and the ID as AAD; app-private folder; orphans removed at start-up; deleted with "delete all data"; not in backups (stated in the backup dialog and privacy policy); web hides the feature | [x] | `receipt_store_test` (encryption at rest, tamper/swap, limits, clean-up, codec), `history_screen_test` (attach, show, copy has none) |

- 2026-11-29 · N5.1–N5.2 · analyze 0 issues · 282/282 passed.

- 2026-11-29 · N5.3 · analyze 0 issues · 291/291 passed.

- 2026-11-29 · N5.4 · analyze 0 issues · 297/297 passed.

## Milestone N6 — Toolchain follow-up and budget alerts
| # | Task | Status | Validation |
|---|---|---|---|
| N6.1 | Gradle 9.3.1 / AGP 9.1.0 / Kotlin 2.4.0 (D-039) | [x] | release APK built; tests passed (commit 3658ed6) |
| N6.2 | flutter_local_notifications 23.0.4 with AGP 9.1.1 and compileSdk 37 (`maxOf(flutter.compileSdkVersion, 37)`); targetSdk unchanged | [x] | release APK built (70.1 MB); merged permissions unchanged. The earlier failure was a one-off Windows file lock in `lintVitalAnalyzeRelease`, cleared by stopping Gradle/Kotlin daemons and deleting `build/app/intermediates/lint-cache` |
| N6.3 | Budget alerts: pure planner (80 % / exceeded, once per level per window, exceeded covers nearly-used, keys pruned after 120 days) + service (serialized checks) + debounced coordinator on transaction/budget changes and at start | [x] | `budget_alerts_test` (planner, service, settings switch) |
| N6.4 | Immediate notifications (`NotificationGateway.show`, `budget_alerts` channel, private lock-screen visibility); device-local settings and sent keys; settings switch asks permission then records a baseline; tap opens Plan → Budgets; Arabic/English text without amounts, generic when names are hidden | [x] | `budget_alerts_test`, `notification_di_test` |

- 2026-11-30 · N6 · analyze 0 issues · 306/306 passed.

## Milestone N7 — Insights, demo data, guided tour, split transactions (owner asked for all)
| # | Task | Status | Validation |
|---|---|---|---|
| N7.1 | Spending insights on Home: category up/down and total pace vs the same days last month, top category this week, no-spend days since the user started; thresholds avoid noise; at most 3 | [x] | `spending_insights_test`, `dashboard_insights_card_test` (text, 200 % Arabic, hidden when empty) |
| N7.2 | Sample data: "Try with sample data" on the empty Home; banner while present; remove from the banner or Settings | [x] | `demo_data_test` (IDs, references, balances, insights, locale, remove exactly, kept account), `demo_data_flow_test` (load → banner → remove) |
| N7.3 | Guided tour: 9 steps (welcome, add, five tabs, settings, done) highlighting real controls; card on the roomier side or centred; Back/Skip/Next; replay from Settings; empty states now scroll at large text | [x] | `guided_tour_test` (order, once, skip, replay, a11y guidelines, 200 % Arabic on 360×780, wide rail layout) |
| N7.4 | Split an expense across 2–10 categories: parts must add up to the total; edit any part to edit the whole purchase; details list the parts and total; delete/undo act on all parts; an existing single expense can be split | [x] | `split_transaction_test` (parts, reports, edit drops parts, validation, storage), `history_screen_test` (split, details, delete + undo) |

- 2026-11-30 · N7.1 · analyze 0 issues · 316/316 passed.
- 2026-11-30 · N7.2 · analyze 0 issues · 324/324 passed.
- 2026-11-30 · N7.3 · analyze 0 issues · 329/329 passed.
- 2026-11-30 · N7.4 · analyze 0 issues · 334/334 passed. Known rough edge: an empty new split row shows its "required" errors as soon as another field changes (form-level validation).

## Next task
Owner checks on real phones (N1.5, N2.4, N3.6, receipts camera, budget alerts, the tour). Candidates next: calmer validation for new split rows, merging split parts into one row in lists, home-screen widget. Owner checks on real phones (N1.5, N2.4, N3.6, receipts camera, budget alerts) are still open.
