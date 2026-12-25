# Security and Privacy Audit

Date: 2026-12-25. Scope: what this branch added or changed, plus a fresh look at
the open findings of `docs/production/PHASE_03_SECURITY_AUDIT.md`. The sensitive
data map and the threat model there still apply.

Method: code review, targeted tests, a scan of the tracked files for secrets,
and a check of every locked package against the pub.dev advisory feed. **No
penetration test, no rooted-device test and no external review were done.** This
report does not claim that the app is unbreakable.

## 1. Findings

| ID | Severity | Finding | Remediation | Verification |
|---|---|---|---|---|
| E-1 | Medium | Encrypted backups used 310,000 PBKDF2-HMAC-SHA256 rounds; current OWASP guidance is 600,000. A stolen backup with a weak password was twice as cheap to attack. | New files use 600,000. The number is in each file and authenticated, so old files open. | `backup_encryption_test`: minimum for new files, file with fewer rounds opens, lowering the number in a file is refused |
| E-2 | Medium | Losing the phone lost everything, without any warning. | Backup reminder (F-5). | `unsaved_entries_test`, `dashboard_backup_card_test` |
| E-3 | Low | Load errors in reports, budgets and categories were not written to the diagnostics log, so a user could not report them. | Logged by type only, as everywhere else. | `reports_cubit_test` |
| E-4 | Low | The new "add from launcher" action can be sent by any app, because the main activity must be exported. | It only opens an empty form. The mode is checked against two known words, no other data is read, and it waits behind the app lock. | Code review; `launcher_quick_add_test`, `quick_add_requests_test`; release build on an emulator: the widget and the reminder stop at the lock, an unknown mode is ignored |
| E-5 | Info | 4-digit PINs are allowed (S-2 in the earlier audit). | Unchanged: lockout from 1 to 60 minutes. A longer PIN is possible. | Existing lock tests |
| E-6 | Info | A backup without a password is possible. | Unchanged by design; the password option comes first and a warning is shown. | Existing tests |

No critical or high finding is open.

## 2. New surfaces

| Surface | What it exposes |
|---|---|
| Home-screen widget | Two buttons. It never reads the app's data. |
| Launcher shortcuts | Two labels. Pending intents are immutable. |
| Daily reminder | A fixed sentence without amounts or names. |
| Circle reminders | No amounts. The circle's name is hidden when the app lock or "hide amounts" is on. |
| Last backup date | A date in the encrypted settings box; not in the backup. |
| One-line entry | Read on the phone. Nothing is sent, and the line itself is not kept. |

Hidden amounts also apply to safe to spend, month in review, money over time
(including its axis and tooltip) and circles.

## 3. Checks

| Check | Result |
|---|---|
| Permissions | Unchanged: biometrics, notifications, boot completed, vibrate. No `INTERNET` in the merged release manifest, see `TESTING_AND_QUALITY_REPORT.md`. |
| Network code | None in `lib` or in the Kotlin code |
| Secrets in tracked files | None. `android/key.properties` is ignored by Git; only an example with placeholders is tracked. |
| OS backup | Disabled, with explicit exclusion rules |
| Known vulnerabilities | 166 hosted packages in `pubspec.lock` checked against the pub.dev advisory API on 2026-12-25. Three advisories exist for `archive` and `http`; all were fixed in versions older than the ones used (3.3.8 and 0.13.3 against 3.6.1 and 1.6.0). **None affects this app.** Native Android libraries are not covered by that feed. |
| New packages | None |

## 4. Dependencies

Major updates were left alone, for the reasons in D-018, D-019, D-020 and D-022:

- `flutter_secure_storage` 11 holds the database key. A mistake there would lose
  all data, so it needs its own release and tests on real phones.
- `file_picker` 13 changes its API and the minimum iOS version.
- `freezed` 4 is blocked by the Flutter SDK's own pins.

`cryptography_flutter` and `file_picker` still use the old way of applying the
Kotlin Gradle plugin. Flutter warns that a future version will refuse to build
such plugins. This is not a security problem, but it will become urgent with a
later Flutter upgrade.

## 5. Remaining risk

- Someone with the unlocked phone, or with root access, can read what the user
  can read.
- A weak backup password stays weak; more rounds only make guessing slower.
- PDF and Excel exports are readable by design.
