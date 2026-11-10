Box files written by the original `hive` 2.2.3 package (the version shipped
before the move to `hive_ce`). `transactions_v2` is AES-encrypted with the
key bytes 0..31 and contains one deleted record (tx-2) to exercise the
compaction log. Used by `test/core/storage/hive_ce_compatibility_test.dart`
to prove existing user databases stay readable. Do not regenerate unless the
legacy format itself is being tested.
