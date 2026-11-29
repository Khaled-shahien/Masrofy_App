/// Versioned storage metadata for the local Hive data model.
class StorageSchema {
  const StorageSchema._();

  /// v4 (2026-11): money stored as integer minor units.
  /// v5 (2026-11): flexible accounts, movements, debts, goals and recurring
  /// payments; transactions reference accounts instead of a wallet enum.
  static const currentVersion = 5;

  static const metadataBoxName = 'storage_metadata_v1';
  static const quarantineBoxName = 'storage_quarantine_v2';
  static const legacyQuarantineBoxName = 'storage_quarantine_v1';

  static const categoriesBoxName = 'categories_v2';
  static const transactionsBoxName = 'transactions_v2';
  static const settingsBoxName = 'settings_v2';
  static const walletBalancesBoxName = 'wallet_balances_v2';
  static const budgetsBoxName = 'budgets_v1';
  static const accountsBoxName = 'accounts_v1';
  static const movementsBoxName = 'movements_v1';
  static const debtsBoxName = 'debts_v1';
  static const goalsBoxName = 'goals_v1';
  static const recurringBoxName = 'recurring_v1';

  /// Encrypted boxes added in schema v5.
  static const featureBoxNames = <String>[
    accountsBoxName,
    movementsBoxName,
    debtsBoxName,
    goalsBoxName,
    recurringBoxName,
  ];

  static const legacyCategoriesBoxName = 'categories_v1';
  static const legacyTransactionsBoxName = 'transactions_v1';
  static const legacySettingsBoxName = 'settings_v1';
  static const legacyWalletBalancesBoxName = 'wallet_balances_v1';
}
