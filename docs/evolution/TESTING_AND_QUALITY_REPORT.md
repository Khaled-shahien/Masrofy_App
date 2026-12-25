# Testing and Quality Report

Date: 2026-12-25, Windows 11, Flutter 3.47.9 / Dart 3.13.7. Only checks that were
run are listed as passed; section 6 lists what was not.

## 1. Automated checks

| Check | Before (`8396211`) | Now |
|---|---|---|
| `dart format` | clean | clean |
| `flutter analyze --fatal-infos` | 0 issues | 0 issues |
| `flutter test` | 416 passed | **527 passed, 0 failed** |
| Goldens (Windows) | pass | pass; updated for the redesign after looking at each image |
| Integration tests on an emulator | – | 2 of 2 passed: first run, and add, find, delete, undo |
| Release bundle, signed and obfuscated | 66.16 MB | **66.69 MB** |

The last run of format, analysis, tests and the bundle was one uninterrupted
run of `tool/build_release.ps1` on the final code. It stops at the first problem.

No test was deleted or weakened. A few were changed because the behaviour they
describe changed, or because of how they scroll; the reasons are in
`DEVELOPMENT_PROGRESS.md`.

## 2. What the 111 new tests cover

- **Rules:** outlook, one-line entry, month review, balance history, unsaved
  entries, daily reminder days, split rows, money circles from first turn to
  the end.
- **Failure paths:** damaged circle terms, a failing backup date, too many turns,
  unknown launcher words, a failing report stream.
- **Compatibility:** a debt from an older version, a backup made with fewer
  key-stretching rounds, a circle through a full backup in both restore modes.
- **Screens:** backup card, month in review, circle flow, reminders in Settings,
  opening the Add sheet from outside.
- **Accessibility:** the existing guideline tests also cover the redesigned
  screens in Arabic and English, light and dark, and at 200 % text.
- **Speed:** time limits for the new calculations with 10,000 transactions.

## 3. Release artifact

| Property | Value |
|---|---|
| Permissions | Biometrics (2), notifications, boot completed, vibrate, and Android's own internal receiver permission. **No Internet.** Read from the merged manifest and from the built APK. |
| Minimum / target SDK | 24 / 36 |
| OS backup | off |
| Signature | verified with `jarsigner` |

## 4. Tried by hand on an emulator

Release build, Android 16 with Google Play, Arabic app on an English phone.

| Tried | Result |
|---|---|
| First run, tour, sample data | Works |
| "coffee 45 cash" in one line | Amount, category and account filled in; after saving, balance, cash account and "left today" each moved by 45 |
| Launcher shortcuts: app open, app closed | Add sheet opens in the right mode |
| Unknown mode sent to the app | Ignored |
| Widget: placed on the home screen, tapped with the app closed | Opens Income |
| Widget and reminder with the app lock on | Stop at the PIN. A wrong PIN is refused; the right one opens the sheet once. Screenshots of the locked app are black. |
| Daily reminder | Nothing planned for today because an entry exists; first one tomorrow at 9 pm. Clock moved forward: it arrived, and tapping it opened the Add sheet |
| Restarting the phone | The planned reminders came back without opening the app |
| Money circle: create, pay, collect | InstaPay +10,000; income unchanged; "you owe it 9,000" |
| Joining a circle that is already running | "4 turns paid" moved the first turn back to August; the payments are dated August to November |
| Hidden amounts | Masked in Plan and circles; the eye shows them for 30 seconds |
| Changing the phone's date | "Today" follows on return to the app |
| Update over an older build | All data kept |
| Dark theme; English | Home in dark; Home, Plan, a circle and the Add sheet in English |
| Crashes in the system log | None |

## 5. Found this way and fixed

Automated tests had not caught these:

1. **The notification icon was an empty circle.** Android draws only the shape of
   the small icon, and the app used its launcher icon. This was already so before
   this work. There is now a proper icon, a rule that keeps it in release builds,
   and a test for both.
2. **Payments in the future.** Joining a running circle without changing the first
   date recorded the turns already paid in the coming months.
3. **Repeats of the wrong kind.** The Income form offered to repeat expenses.
4. **"9:00 م".** Reminder hours used Latin digits in Arabic.

## 6. Not verified

- **Any real phone.** All device checks ran on an emulator.
- Fingerprint and face unlock, camera and "Save as" with this build.
- iOS: compiled by CI only; no shortcuts or widget there.
- TalkBack with a person, and tests with real users.
- Android versions other than 16 in this round.
