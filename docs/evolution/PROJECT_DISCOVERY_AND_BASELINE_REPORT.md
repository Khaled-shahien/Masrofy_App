# Project Discovery and Baseline Report

Date: 2026-12-25. Branch `feat/product-evolution`, started from `8396211`
(`main`). Everything below was read in the code or measured on this machine
(Windows 11, 8 logical CPUs, 16 GB RAM) unless it says otherwise.

## 1. What the app is

Masrofy (مصروفي) is a private, offline, Arabic-first money tracker for
individuals in Egypt. No account, no server, no analytics, no ads and no
network calls. Its identity, which this work keeps:

- everything stays on the phone, encrypted;
- plain Egyptian Arabic first, English second;
- it records money, it never moves money and never asks for bank secrets.

## 2. Architecture

| Layer | Content |
|---|---|
| `presentation` | Screens, widgets, Cubits (`flutter_bloc`) |
| `domain` | Entities, use cases, repository contracts, `Money` (integer minor units) |
| `data` | Hive CE boxes encrypted with AES, backup, CSV import, Excel and PDF export |
| `core` | Theme, notifications, security, storage migrations, diagnostics, feedback |
| `di`, `routing` | `get_it`; `go_router` with five tabs plus settings routes |

About 46,500 lines of Dart in `lib` (generated localization included), 98 test
files, 675 localized strings in two languages. State flows one way: a Hive box
changes, a repository emits a snapshot, a Cubit computes a state, widgets
render it. Decoded records are cached, so a change decodes one record, not all.

## 3. Feature inventory (all of it must keep working)

| Area | Features |
|---|---|
| Entry | Expense, income, transfer, refund, duplicate, split purchase, encrypted receipt photo, note, person, frequent-category chips |
| Accounts | Cash, wallets, bank, cards with credit limit, savings; transfers; reconcile; archive |
| Plan | Budgets (monthly, weekly, custom; copy last month), bills and installments, savings goals, debts |
| Home | Balance, period totals, budgets near their limit, insights, upcoming bills, debts, recent activity |
| Activity | List by day, calendar, transfers; search; 8 filters; totals of the result |
| Reports | Period and custom range, comparison with the same days before, donut, trend, PDF and Excel export |
| Data | Encrypted backup, restore (replace or merge) with rollback, CSV import, delete all, sample data |
| Safety | PIN and biometrics with escalating lockout, hidden amounts, screenshot protection |
| Reminders | Bill reminders and budget alerts, both off by default |
| Settings | Language, light/dark/system theme, sounds, haptics, diagnostics export |

## 4. UI and UX assessment

Based on the code and the nine screenshots in `docs/screenshots`.

| # | Finding | Effect |
|---|---|---|
| U-1 | Colours are `ColorScheme.fromSeed` with no tuning. The balance card, FAB and selected tab share one bright cyan. | Looks like a default template; the most important number does not feel special. |
| U-2 | Every block is an outlined card on a near-identical background. | No hierarchy: all blocks weigh the same. |
| U-3 | The theme sets five text styles and no font, so Arabic uses whatever the phone has although Noto Sans Arabic ships in the app. | Different look on every phone; 1.6 MB of fonts are used only for PDFs. |
| U-4 | The app bar shows the app name on every tab and pages repeat their own title below it. | Wasted space; the bar says nothing about where you are. |
| U-5 | Transaction rows carry a type badge and a delete button although colour, sign and swipe already say the same. | Subtitles wrap to two lines; deleting is one careless tap away. |
| U-6 | Filters sit open above the content in Activity and Reports. | The answer starts below the fold. |
| U-7 | The Add sheet uses a dropdown for the category and full-width switches for split and refund. | The most frequent action needs the most reading. |
| U-8 | Accounts puts each group in its own card with a header; Budgets repeats the same figures twice. | Little information per screen. |
| U-9 | Settings is one long list of cards. | Hard to scan. |
| U-10 | Onboarding is one icon and text per page. | Does not show what the app does. |

Good and kept: RTL, plain wording, undo for deletions, hidden amounts,
reduced-motion support, loading, empty and error states, 200 % text support.

## 5. Technical strengths

- Exact money arithmetic, pure and tested domain rules, strict lints with zero
  findings, crash-safe writes, migrations with quarantine for bad records.
- Notifications are planned by pure functions and reconciled through one entry
  point. No exact-alarm permission.
- CI covers format, analysis, generated code, tests in random order, coverage,
  goldens, Android bundle, iOS build and emulator tests.

## 6. Weaknesses and technical debt

| # | Severity | Finding |
|---|---|---|
| T-1 | Medium | Losing the phone loses all data, and nothing reminds the user to back up. The app does not even know when the last backup was made. |
| T-2 | Medium | Backup files use 310,000 PBKDF2-HMAC-SHA256 rounds; OWASP now recommends 600,000. |
| T-3 | Low | `ReportsCubit` drops load errors without logging them. |
| T-4 | Low | `ThemeData` is rebuilt on every settings change, including each reveal of hidden amounts. |
| T-5 | Low | `add_transaction_sheet.dart` (about 880 lines) and `settings_screen.dart` (836) mix several responsibilities. |
| T-6 | Low | Home creates its own `BudgetsCubit`, a second subscription to the same data. |
| T-7 | Info | 64 packages have newer versions outside the allowed ranges. None is known to be unsafe; see the security report. |

## 7. Baseline measurements (unchanged code)

| Check | Result |
|---|---|
| `flutter analyze` | 0 issues |
| `flutter test` | 416 passed: 247 core, data, domain, l10n; 151 presentation, startup; 16 accessibility, golden, app; 2 performance |
| Large history (10,000 transactions, debug, this machine) | cold decode 6,202 ms, warm decode 5, dashboard 16, balances 11, monthly report 53, budgets 23, insights 63, calendar 45, day groups 50 ms |

Earlier numbers from the transformation report (2026-12-22, release build on a
slow emulator, not repeated here): first read 326 ms, memory 93 MB, bundle
66.2 MB. The cold decode above is dominated by parsing local dates, which is
much slower on Windows than on Android (0.66 s on an emulator).

## 8. Security posture

AES-encrypted boxes with a key in the Android Keystore or iOS Keychain;
AES-256-GCM backups with a passphrase; OS backup disabled; PIN with lockouts
measured on the boot clock; no Internet permission in the release manifest.
Details and new findings: `SECURITY_AND_PRIVACY_AUDIT.md`.

## 9. Opportunities and recommended priorities

1. A design system with its own identity, then every screen on top of it.
2. Answer the daily question "how much can I still spend?".
3. Make entry as fast as writing a note.
4. Protect people from losing their data (T-1).
5. Features that fit Egypt: money circles (جمعيات) are common and untracked.
6. Reach the app faster: launcher shortcuts and a home-screen widget.

Tasks, order and status: `MASTER_EVOLUTION_ROADMAP.md`.
