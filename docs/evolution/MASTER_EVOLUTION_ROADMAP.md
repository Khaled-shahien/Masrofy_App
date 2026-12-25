# Master Evolution Roadmap

Statuses: `NOT_STARTED`, `IN_PROGRESS`, `BLOCKED`, `COMPLETED`,
`NEEDS_VERIFICATION`. What was done for each task, with files and checks, is in
`DEVELOPMENT_PROGRESS.md`. This table is the place to resume from.

## Order and reasons

1. **Design system first.** Every later screen uses it, so nothing is built
   twice.
2. **Screens in order of use:** shell, Home, Add, Activity, then the rest.
3. **Features on top of the new screens,** those without new storage first.
4. **Security and speed** alongside; final measurements at the end.

## Stage A: design system and screens

| ID | Task | Priority | Status |
|---|---|---|---|
| A-1 | Palette, typography, surfaces, component themes | P0 | COMPLETED |
| A-2 | Shared widgets: hero card, section, segmented control, grouped list, progress | P0 | COMPLETED |
| A-3 | Shell: titles per tab, navigation, Add button | P0 | COMPLETED |
| A-4 | Home | P0 | COMPLETED |
| A-5 | Add transaction sheet | P0 | COMPLETED |
| A-6 | Activity: rows, day groups, filters in a sheet | P0 | COMPLETED |
| A-7 | Accounts and account details | P1 | COMPLETED |
| A-8 | Plan: budgets, bills, goals, debts | P1 | COMPLETED |
| A-9 | Reports: result first, filters in a sheet | P1 | COMPLETED |
| A-10 | Settings in groups | P1 | COMPLETED |
| A-11 | Onboarding | P1 | COMPLETED |

## Stage B: features

| ID | Task | Priority | Status |
|---|---|---|---|
| B-1 | F-1 and F-2: safe to spend and cash forecast | P1 | COMPLETED |
| B-2 | F-3 and F-4: one-line entry, learned categories, repeats | P1 | COMPLETED |
| B-3 | F-5: last backup and backup reminder | P1 | COMPLETED |
| B-4 | F-10: daily reminder | P2 | COMPLETED |
| B-5 | F-6: month in review | P2 | COMPLETED |
| B-6 | F-8: split purchase as one row | P2 | COMPLETED |
| B-7 | F-9: launcher shortcuts and home-screen widget (Android) | P2 | COMPLETED |
| B-8 | F-7: money circles | P2 | COMPLETED |
| B-9 | F-11: money over time | P2 | COMPLETED |

## Stage C: quality

| ID | Task | Priority | Status |
|---|---|---|---|
| C-1 | Backup key stretching at 600,000 rounds, old files still open | P1 | COMPLETED |
| C-2 | Theme built once, no duplicate subscriptions, reports errors logged | P1 | COMPLETED |
| C-3 | Dependency check | P1 | COMPLETED |
| C-4 | Performance measured before and after | P1 | COMPLETED |
| C-5 | Full tests, analysis, release build, run on an emulator | P0 | COMPLETED |
| C-6 | Reports in `docs/evolution` | P0 | COMPLETED |
| C-7 | Real phones, biometrics, TalkBack, iOS | P1 | BLOCKED (needs devices and people, see `PENDING_USER_DECISIONS.md`) |

## Future

Launcher shortcuts and widget on iOS (needs a Mac), month starting on payday,
encrypted sync between two phones, partial payments of a bill.
