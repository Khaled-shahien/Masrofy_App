import '../../domain/entities/account.dart';

/// Maps a storage-schema ≤ 4 wallet enum name to its account ID
/// (DECISIONS D-026). Returns `null` for `null`; throws [FormatException]
/// for any other unknown value so the record is quarantined, as before.
String? legacyWalletAccountId(Object? walletName) {
  return switch (walletName) {
    null => null,
    'cash' => LegacyAccountIds.cash,
    'instaPay' => LegacyAccountIds.instaPay,
    'vodafoneCash' => LegacyAccountIds.vodafoneCash,
    _ => throw const FormatException('Invalid legacy wallet value.'),
  };
}
