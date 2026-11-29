/// The fixed wallets of storage schema ≤ 4. Kept only to read legacy
/// records; new code uses accounts (DECISIONS D-026).
enum WalletType {
  /// Physical cash tracked by the user.
  cash,

  /// The user's InstaPay balance.
  instaPay,

  /// The user's Vodafone Cash balance.
  vodafoneCash,
}
