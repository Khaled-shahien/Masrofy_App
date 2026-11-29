# Final Security Review — Product Evolution

Date: 2026-11-29. Scope: everything added on top of the hardened baseline (`docs/AUDIT.md`, `docs/FINAL_REPORT.md`). Method: manual review of the diff against MASVS storage/privacy/code-quality controls and the threat model below. No automated SAST tool was run.

## 1. What changed in the attack surface

| Area | Change | Assessment |
|---|---|---|
| Network | None. Still no network calls, no SDKs, no analytics. | ✅ unchanged |
| Permissions | `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` (optional bill reminders, N1). No exact-alarm, camera, contacts or SMS permissions. | ✅ requested only when reminders are enabled |
| Local storage | 5 new Hive boxes (accounts, movements, debts, goals, recurring). | ✅ Opened with the same AES cipher; key stays in Keystore/Keychain. Listed in `allBoxNames` so "reset local data" deletes them. |
| New personal data | Account names, notes, people's names (debts). | ✅ Encrypted at rest; never logged. Account editor carries an explicit hint: never enter card numbers, passwords or PINs. No field asks for them. |
| Backups | Format v3 now includes debts (people's names) and goals. | ✅ Updated (N2): password protection is offered first on every export — PBKDF2-HMAC-SHA256 (310k iterations) + AES-256-GCM with an authenticated header (D-032). Plain exports remain possible with the warning. |
| Input parsing | New codecs for five record types. | ✅ Strict decoding; malformed records throw `FormatException` and are quarantined by the migration manager. Backup restore validates IDs, uniqueness and references before writing and rolls back on failure. |
| Logging | `AppLogger.error` used in new cubits. | ✅ Logs exception objects only; domain exceptions' `toString` contains a reason enum, never names or amounts. |
| CSV import (N3) | Untrusted file, parsed in-house. | ✅ ≤ 2 MB and ≤ 5,000 rows, UTF-8 only (binary rejected), strict per-cell parsing with rows rejected rather than guessed, preview before any write, one batch write, deterministic IDs prevent duplicates. Cell text is stored as plain note text, never evaluated. |
| Integrations | None. | ✅ No scraping, SMS reading or accessibility tricks. UI states that balances are manual (`accountsManualNote`). |

## 2. Findings fixed during the final audit

| ID | Finding | Fix |
|---|---|---|
| F-1 | Deleting an account left dangling optional references (category default account, bill account, goal "kept in"). A user's own backup would then fail validation on restore — a data-availability issue. | `AccountService.deleteAccount` clears those references first; restore also clears dangling optional references instead of rejecting the file. Tests added. |
| F-2 | Upgrading from storage schema ≤ 3 ran the v4 rewrite first, which already converted `wallet` to `accountId`; the v5 step then missed those wallets and created no accounts, so transactions pointed to non-existent accounts. | v5 also recognizes legacy account IDs. Regression test covers a v3 → v5 upgrade. |

## 3. Threat model deltas

| Threat | Mitigation |
|---|---|
| Device loss / shoulder surfing | Existing app lock, app-switcher privacy and "hide amounts" apply to every new screen (amounts go through `formatMoneyIn`, which honors masking). |
| Backup file shared or leaked | Password-encrypted backups (N2). Residual risk: weak passwords (minimum 8 characters, no strength meter) and users who choose a plain export. |
| Data corruption during upgrade | Ordered, idempotent migrations; legacy wallet box kept untouched; quarantine for malformed records; tests for v3→v5 and v4→v5. |
| Duplicate financial records | Paid bill occurrences use deterministic transaction IDs — re-marking overwrites. |
| Misleading financial picture | Transfers, adjustments and debts are separate entities and never counted as income/expense; card debt is never counted as available money. |

## 4. Not claimed
No claim of being "secure" in absolute terms. Device-level checks (rooted device behavior, real Keystore) were not re-run in this session.
