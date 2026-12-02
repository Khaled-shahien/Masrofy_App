# Phase 3 — Security & Privacy Audit

Date: 2026-12-02. Scope: the whole app as shipped at `4839548` plus this mission's fixes. Method: code review against OWASP MASVS (storage, crypto, auth, network, platform, code quality) plus targeted tests. No automated SAST or penetration tool was run, and no device-level attacks (root, memory dumps) were performed.

## 5.1 Sensitive data map
| Data | Where stored | Protection | Leaves the device? |
|---|---|---|---|
| Transactions, balances, accounts, budgets, bills, goals, debts (people's names), notes | Hive boxes in app-private storage | AES-256 (Hive cipher), key in Android Keystore / iOS Keychain via `flutter_secure_storage` | Only in files the user exports |
| Receipt photos | App support folder `receipts/` | AES-256-GCM per file, random key in Keystore/Keychain, receipt ID as AAD | Never (not in backups) |
| App-lock PIN | Secure storage | Salted, iterated SHA-256; lockout after 5 failures (1 → 60 min) | Never |
| Backup files | Wherever the user saves them | Optional password: PBKDF2-HMAC-SHA256 (310k) + AES-256-GCM; plain exports show a warning | By user choice |
| Excel/PDF exports | User-chosen location | None (they are reports for people), and the user chooses where they go | By user choice |
| Diagnostics log | App support folder | Messages scrubbed; no amounts or names logged | Only if the user exports it |
| Settings (language, theme, flags) | Settings box (encrypted) | Hive cipher | In backups (safe subset only; PIN and keys excluded) |

## 5.2 Local storage findings
- **Fixed (A-2):** `image_picker` and `file_picker` left plaintext copies in the cache:
  - receipt camera originals, resized copies and gallery copies;
  - chosen backup files, which could be unencrypted;
  - CSV bank statements.

  They are now deleted right after reading, and leftovers are swept at start. Test: `picker_cleanup_test`.
- Android `allowBackup=false` with explicit backup and data-extraction rules, so no cloud or ADB backup of app data.
- "Delete all local data" also deletes receipt photos and their key.

## 5.3 Authentication / app lock
- PIN 4–8 digits plus optional biometrics (`local_auth`, platform API). Lockout schedule after 5 failures. Lock on background (paused/inactive/hidden), with content obscured in the app switcher and `FLAG_SECURE` on Android when privacy is on.
- The app lock is a UI gate. Data at rest is protected separately by the Keystore-held encryption key, so the lock is not the only protection.
- Residual: a 4-digit PIN has 10,000 combinations. Lockout makes online guessing slow, but someone who extracts the secure-storage contents from a rooted device could brute-force the hash offline. Recommend 6+ digits in the UI copy (P3).

## 5.4 Logging and debugging
- Exactly one `debugPrint`, in `AppLogger`, and only when `debugPrintEnabled` (debug builds). There is no `print` in `lib/`.
- No hard-coded secrets, API keys, tokens, endpoints or test credentials (`grep` for `http`, `api_key`, `secret`, `password =` found only crypto type names).
- Release builds use R8 minify, resource shrink and Dart `--obfuscate` (`tool/build_release.*`).

## 5.5 Network
- No network code and no `INTERNET` permission in the release manifest (verified on the merged manifest). Nothing to pin or validate.

## 5.6 Privacy exposure
| Surface | Behaviour |
|---|---|
| Screenshots / recents | Obscured on background; `FLAG_SECURE` with privacy mode |
| Notifications | No amounts, ever. Bill and category names are hidden when app lock or "hide amounts" is on. Android lock-screen visibility is private. |
| Clipboard | The app never writes to the clipboard |
| Analytics / crash SDKs | None |
| File sharing | Only through the system share/save sheet the user opens |

## 5.7 Wallet and banking safety
- No field asks for card numbers, wallet PINs, passwords or OTPs. The account editor says not to enter them.
- No integration with Vodafone Cash, e& Cash, Orange Cash, WE Pay, InstaPay, Meeza or banks. Balances are entered by the user, and the UI says so (`accountsManualNote`). Preset names are plain labels and use no official logos.
- The app cannot move money.

## 5.8 Supply chain
See Phase 8. No telemetry SDKs. Every plugin comes from pub.dev with a verified or known publisher.

## Findings summary
| ID | Severity | Finding | Status |
|---|---|---|---|
| S-1 | P1 | Plaintext picker copies in cache (A-2) | Fixed + test |
| S-2 | P3 | 4-digit PINs are allowed | Open: copy change only. 6 digits are suggested in the docs. |
| S-3 | P2 | Plain (unencrypted) backup export remains possible | By design. It is behind an explicit warning, and the password option is offered first. |
No P0 security issue was found.
