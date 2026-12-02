# Phase 4 — Database, Migration & Recovery

## Storage design
- Hive CE boxes of JSON strings, opened with an AES cipher. The 256-bit key is generated once and kept in Keystore/Keychain.
- Boxes: transactions, categories, budgets, settings, legacy wallets (kept read-only), accounts, movements, debts, goals, recurring.
- Schema version **5** (`StorageSchema.currentVersion`). Records added since then use optional keys, with no schema bump needed (see Phase 2.6).
- No SQL, so there are no indexes. Reads decode through a per-record cache (`DecodeCache`), and change bursts are coalesced into one reload.
- Measured on an emulator: cold decode of 10,000 transactions takes 656 ms (debug), warm 20 ms.

## Migrations
- Ordered, idempotent steps up to `accounts-v5`. Legacy wallets map to deterministic accounts (D-026). The legacy wallet box is never deleted.
- Malformed records are quarantined, not dropped silently, and not allowed to crash the app.
- Tests: `storage_migration_manager_test` covers v3→v5 and v4→v5 upgrades, re-run idempotency, identical balances after the upgrade, and legacy box retention.
- A failed migration leaves the stored version unchanged, so the next start retries. Startup failures show a recovery screen. Its reset requires explicit confirmation (`startup_recovery_test`).

## Concurrency
- All writes come from the UI isolate through repositories. Hive serialises writes per box.
- Notification and budget-alert checks are serialised, so concurrent calls coalesce.
- Multi-record operations are written as batches: split parts, CSV import, demo data.
- A transfer is one record, so it cannot be half-written.

## Backup & restore (tested)
| Case | Behaviour | Test |
|---|---|---|
| Build v3 backup (plain or password) | Full snapshot, safe settings only | `backup_restore_service_test`, `backup_encryption_test` |
| Restore preview / mode | User picks merge or replace; replace needs typed confirmation | settings widget tests |
| Wrong password / tampered file | Rejected, nothing written, user can retry | encrypted restore tests |
| Invalid / corrupted / partial JSON | Rejected before any write | "rejects unsupported and corrupted…", "rejects partial records…" |
| Newer schema | Rejected with a message | "rejects backups written by a newer storage schema" |
| Older v1/v2 backups | Converted (wallet balances → accounts) | v1/v2 tests |
| Duplicate IDs / unknown references | Rejected; dangling optional references cleared | duplicate/reference tests |
| Write failure mid-restore | Previous state restored (rollback) | "rolls back previous state…" |
| Newer fields (refund, split, receipt, budget cadence) | Survive round trip | **new** round-trip test |
| Receipt photos | Not in backups; a restored record shows "photo not on this phone" | receipt tests |

Merge mode deduplicates by ID, with imported records winning. Data is never overwritten silently: replace mode requires a typed confirmation.

## Result
No destructive migration and no silent overwrite was found. The interrupted-restore case is covered by the rollback test (simulated failing write). A real process kill mid-restore was not tested on a device (UNVERIFIED).
