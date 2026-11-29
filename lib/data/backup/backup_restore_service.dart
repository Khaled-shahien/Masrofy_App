import 'dart:convert';
import 'dart:typed_data';

import '../../core/diagnostics/app_logger.dart';
import '../../core/export/export_file_namer.dart';
import '../../core/settings/app_settings_store.dart';
import '../../core/storage/storage_schema.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/account_movement.dart';
import '../../domain/entities/debt.dart';
import '../../domain/entities/exported_file.dart';
import '../../domain/entities/recurring_payment.dart';
import '../../domain/entities/savings_goal.dart';
import '../../domain/repositories/record_store.dart';
import '../../domain/value_objects/money.dart';
import '../catalog/account_presets.dart';
import '../datasources/budgets/budget_local_data_source.dart';
import '../datasources/categories/category_local_data_source.dart';
import '../datasources/transactions/transaction_local_data_source.dart';
import '../datasources/wallets/wallet_balance_local_data_source.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/feature_record_codecs.dart';
import '../models/financial_transaction_model.dart';
import '../models/wallet_balance_model.dart';
import 'backup_encryption.dart';

/// Supported restore strategies for an imported backup.
enum BackupImportMode {
  /// Replace all local data with the validated backup contents.
  replace,

  /// Merge records by stable IDs. Imported records win conflicts.
  merge,
}

/// Safe categories of backup/restore failures.
enum BackupRestoreFailureReason {
  malformed,
  unsupportedVersion,
  validation,
  writeFailure,

  /// The file is encrypted and no passphrase was given.
  passphraseRequired,

  /// The passphrase is wrong (or the encrypted file was modified).
  wrongPassphrase,
}

/// Exception used for user-safe backup/restore failures.
class BackupRestoreException implements Exception {
  /// Creates a backup exception with a safe [message].
  const BackupRestoreException(this.reason, this.message);

  /// The high-level failure reason.
  final BackupRestoreFailureReason reason;

  /// Safe diagnostic text that must not include financial records.
  final String message;

  @override
  String toString() => 'BackupRestoreException($reason): $message';
}

/// Summary of a successful restore operation.
class BackupRestoreResult {
  const BackupRestoreResult({
    required this.mode,
    required this.transactionCount,
    required this.categoryCount,
    required this.budgetCount,
    required this.accountCount,
    this.debtCount = 0,
    this.goalCount = 0,
    this.recurringCount = 0,
  });

  final BackupImportMode mode;
  final int transactionCount;
  final int categoryCount;
  final int budgetCount;
  final int accountCount;
  final int debtCount;
  final int goalCount;
  final int recurringCount;
}

/// The schema v5 feature stores included in backups.
class BackupFeatureStores {
  const BackupFeatureStores({
    required this.accounts,
    required this.movements,
    required this.debts,
    required this.goals,
    required this.recurring,
  });

  final RecordStore<Account> accounts;
  final RecordStore<AccountMovement> movements;
  final RecordStore<Debt> debts;
  final RecordStore<SavingsGoal> goals;
  final RecordStore<RecurringPayment> recurring;
}

/// Creates and restores local Masrofy backups.
class BackupRestoreService {
  /// Creates a backup service over the local data sources.
  BackupRestoreService({
    required this._transactionDataSource,
    required CategoryLocalDataSource categoryDataSource,
    required this._budgetDataSource,
    required this._walletBalanceDataSource,
    required this._settingsStore,
    required this._features,
    this._resetCategories = const [],
    this._resetAccounts = const [],
    ExportFileNamer? namer,
    this._now,
    this._appVersion,
    BackupEncryption? encryption,
  }) : _encryption = encryption ?? BackupEncryption(),
       _categoryDataSource = categoryDataSource,
       _namer = namer ?? const ExportFileNamer();

  /// v2 (2026-11): money stored as integer minor units. v1 files (amounts as
  /// floating-point pounds) are still accepted and converted on restore.
  /// v3 (2026-11): accounts, movements, debts, goals and recurring payments;
  /// v1/v2 wallet balances are converted to accounts on restore.
  static const int backupFormatVersion = 3;

  /// Oldest backup format this version can restore.
  static const int minimumSupportedBackupFormatVersion = 1;

  final TransactionLocalDataSource _transactionDataSource;
  final CategoryLocalDataSource _categoryDataSource;
  final BudgetLocalDataSource _budgetDataSource;
  final WalletBalanceLocalDataSource _walletBalanceDataSource;
  final AppSettingsStore _settingsStore;
  final BackupFeatureStores _features;
  final BackupEncryption _encryption;
  final Iterable<CategoryModel> _resetCategories;

  /// Accounts recreated by [deleteAllLocalData] (the default cash account).
  final Iterable<Account> _resetAccounts;
  final ExportFileNamer _namer;
  final DateTime Function()? _now;
  final String? _appVersion;

  /// Builds a complete local backup as a JSON file.
  /// Whether [bytes] is a passphrase-protected backup.
  static bool isEncrypted(Uint8List bytes) =>
      BackupEncryption.isEncrypted(bytes);

  /// Builds a complete local backup; encrypted when [passphrase] is given.
  Future<ExportedFile> buildBackupFile({String? passphrase}) async {
    final snapshot = await _readSnapshot();
    final payload = <String, dynamic>{
      'backupFormatVersion': backupFormatVersion,
      'schemaVersion': StorageSchema.currentVersion,
      'createdAt': (_now?.call() ?? DateTime.now()).toIso8601String(),
      'appVersion': _appVersion,
      'data': snapshot.toJson(),
    };
    const encoder = JsonEncoder.withIndent('  ');
    final plain = Uint8List.fromList(utf8.encode(encoder.convert(payload)));
    return ExportedFile(
      fileName: _namer.backupJson(),
      mimeType: 'application/json',
      bytes: passphrase == null
          ? plain
          : await _encryption.encrypt(plain, passphrase),
    );
  }

  /// Restores a validated backup file using [mode].
  Future<BackupRestoreResult> restoreBackupBytes(
    Uint8List bytes, {
    required BackupImportMode mode,
    String? passphrase,
  }) async {
    final imported = _decodeBackup(await _openBytes(bytes, passphrase));
    final target = switch (mode) {
      BackupImportMode.replace => imported,
      BackupImportMode.merge => await _mergeWithCurrent(imported),
    };
    final rollback = await _readSnapshot();

    try {
      await _applySnapshot(target);
      await _verifySnapshot(target);
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('backup', error, stackTrace: stackTrace);
      await _restoreRollback(rollback);
      throw const BackupRestoreException(
        BackupRestoreFailureReason.writeFailure,
        'Backup restore failed safely.',
      );
    }

    return target.toResult(mode);
  }

  Future<Uint8List> _openBytes(Uint8List bytes, String? passphrase) async {
    if (!BackupEncryption.isEncrypted(bytes)) {
      return bytes;
    }
    if (passphrase == null) {
      throw const BackupRestoreException(
        BackupRestoreFailureReason.passphraseRequired,
        'Backup is encrypted.',
      );
    }
    try {
      return await _encryption.decrypt(bytes, passphrase);
    } on BackupEncryptionException catch (error) {
      throw switch (error.failure) {
        BackupEncryptionFailure.wrongPassphraseOrTampered =>
          const BackupRestoreException(
            BackupRestoreFailureReason.wrongPassphrase,
            'Wrong passphrase or modified file.',
          ),
        BackupEncryptionFailure.malformed => const BackupRestoreException(
          BackupRestoreFailureReason.malformed,
          'Encrypted backup is malformed.',
        ),
      };
    }
  }

  /// Deletes local financial data and restores required default categories.
  Future<void> deleteAllLocalData() async {
    final rollback = await _readSnapshot();
    final target = _BackupSnapshot(
      transactions: const [],
      categories: _sortById(_resetCategories),
      budgets: const [],
      accounts: List.unmodifiable(_resetAccounts),
      movements: const [],
      debts: const [],
      goals: const [],
      recurring: const [],
      settings: const AppSettingsSnapshot.defaults(),
    );

    try {
      await _applySnapshot(target);
      await _verifySnapshot(target);
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('backup', error, stackTrace: stackTrace);
      await _restoreRollback(rollback);
      throw const BackupRestoreException(
        BackupRestoreFailureReason.writeFailure,
        'Local data reset failed safely.',
      );
    }
  }

  Future<_BackupSnapshot> _readSnapshot() async {
    return _BackupSnapshot(
      transactions: _sortById(await _transactionDataSource.getTransactions()),
      categories: _sortById(await _categoryDataSource.getCategories()),
      budgets: _sortById(await _budgetDataSource.getBudgets()),
      accounts: _sortById(await _features.accounts.getAll()),
      movements: _sortById(await _features.movements.getAll()),
      debts: _sortById(await _features.debts.getAll()),
      goals: _sortById(await _features.goals.getAll()),
      recurring: _sortById(await _features.recurring.getAll()),
      settings: _settingsStore.safeSnapshot,
    );
  }

  _BackupSnapshot _decodeBackup(Uint8List bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Backup root must be a map.');
      }
      final formatVersion = decoded['backupFormatVersion'];
      if (formatVersion is! int ||
          formatVersion < minimumSupportedBackupFormatVersion ||
          formatVersion > backupFormatVersion) {
        throw const BackupRestoreException(
          BackupRestoreFailureReason.unsupportedVersion,
          'Unsupported backup version.',
        );
      }
      final schemaVersion = decoded['schemaVersion'];
      if (schemaVersion is! int || schemaVersion < 1) {
        throw const FormatException('Invalid schema version.');
      }
      if (schemaVersion > StorageSchema.currentVersion) {
        // Written by a newer app; fields we do not know would be lost.
        throw const BackupRestoreException(
          BackupRestoreFailureReason.unsupportedVersion,
          'Backup was created by a newer app version.',
        );
      }
      final createdAt = decoded['createdAt'];
      if (createdAt is! String || DateTime.tryParse(createdAt) == null) {
        throw const FormatException('Invalid backup timestamp.');
      }
      final data = decoded['data'];
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Backup data must be a map.');
      }
      return _BackupSnapshot.fromJson(data, formatVersion: formatVersion);
    } on BackupRestoreException {
      rethrow;
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('backup', error, stackTrace: stackTrace);
      throw const BackupRestoreException(
        BackupRestoreFailureReason.malformed,
        'Backup file is malformed.',
      );
    }
  }

  Future<_BackupSnapshot> _mergeWithCurrent(_BackupSnapshot imported) async {
    final current = await _readSnapshot();
    return _BackupSnapshot(
      transactions: _mergeById(current.transactions, imported.transactions),
      categories: _mergeById(current.categories, imported.categories),
      budgets: _mergeById(current.budgets, imported.budgets),
      accounts: _mergeById(current.accounts, imported.accounts),
      movements: _mergeById(current.movements, imported.movements),
      debts: _mergeById(current.debts, imported.debts),
      goals: _mergeById(current.goals, imported.goals),
      recurring: _mergeById(current.recurring, imported.recurring),
      settings: imported.settings,
    );
  }

  Future<void> _applySnapshot(_BackupSnapshot snapshot) async {
    await _categoryDataSource.replaceCategories(snapshot.categories);
    await _transactionDataSource.replaceTransactions(snapshot.transactions);
    await _budgetDataSource.replaceBudgets(snapshot.budgets);
    await _features.accounts.replaceAll(snapshot.accounts);
    await _features.movements.replaceAll(snapshot.movements);
    await _features.debts.replaceAll(snapshot.debts);
    await _features.goals.replaceAll(snapshot.goals);
    await _features.recurring.replaceAll(snapshot.recurring);
    // Legacy calibration records are superseded by accounts (schema v5).
    await _walletBalanceDataSource.replaceWalletBalances(const []);
    await _settingsStore.restoreSafeSnapshot(snapshot.settings);
  }

  Future<void> _verifySnapshot(_BackupSnapshot expected) async {
    final actual = await _readSnapshot();
    if (jsonEncode(actual.toJson()) != jsonEncode(expected.toJson())) {
      throw const BackupRestoreException(
        BackupRestoreFailureReason.writeFailure,
        'Backup restore verification failed.',
      );
    }
  }

  Future<void> _restoreRollback(_BackupSnapshot rollback) async {
    try {
      await _applySnapshot(rollback);
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('backup', error, stackTrace: stackTrace);
      throw const BackupRestoreException(
        BackupRestoreFailureReason.writeFailure,
        'Backup restore rollback failed.',
      );
    }
  }
}

class _BackupSnapshot {
  const _BackupSnapshot({
    required this.transactions,
    required this.categories,
    required this.budgets,
    required this.accounts,
    required this.movements,
    required this.debts,
    required this.goals,
    required this.recurring,
    required this.settings,
  });

  final List<FinancialTransactionModel> transactions;
  final List<CategoryModel> categories;
  final List<BudgetModel> budgets;
  final List<Account> accounts;
  final List<AccountMovement> movements;
  final List<Debt> debts;
  final List<SavingsGoal> goals;
  final List<RecurringPayment> recurring;
  final AppSettingsSnapshot settings;

  factory _BackupSnapshot.fromJson(
    Map<String, dynamic> json, {
    required int formatVersion,
  }) {
    final transactions = _sortById(
      _records(json, 'transactions').map(FinancialTransactionModel.fromJson),
    );
    final rawCategories = _sortById(
      _records(json, 'categories').map(CategoryModel.fromJson),
    );
    final settings = AppSettingsSnapshot.fromJson(_record(json, 'settings'));
    List<T> features<T extends Object>(
      String field,
      T Function(Map<String, dynamic>) decode,
    ) => _sortById(_records(json, field).map(decode));

    final accounts = formatVersion >= 3
        ? features('accounts', FeatureRecordCodecs.account.fromJson)
        : _legacyAccounts(
            walletBalances: _records(
              json,
              'walletBalances',
            ).map(WalletBalanceModel.fromJson),
            transactions: transactions,
            categories: rawCategories,
            localeCode: settings.localeCode,
          );
    // Optional pointers (category default, bill account, goal "kept in")
    // to an account that no longer exists are cleared, not rejected.
    final accountIds = {for (final account in accounts) account.id};
    bool dangling(String? id) => id != null && !accountIds.contains(id);
    final categories = [
      for (final category in rawCategories)
        dangling(category.defaultAccountId)
            ? category.copyWith(defaultAccountId: null)
            : category,
    ];
    final snapshot = _BackupSnapshot(
      transactions: transactions,
      categories: categories,
      budgets: _sortById(_records(json, 'budgets').map(BudgetModel.fromJson)),
      accounts: accounts,
      movements: formatVersion >= 3
          ? features('movements', FeatureRecordCodecs.movement.fromJson)
          : const [],
      debts: formatVersion >= 3
          ? features('debts', FeatureRecordCodecs.debt.fromJson)
          : const [],
      goals: formatVersion >= 3
          ? [
              for (final goal in features(
                'goals',
                FeatureRecordCodecs.goal.fromJson,
              ))
                dangling(goal.linkedAccountId)
                    ? goal.copyWith(clearLinkedAccount: true)
                    : goal,
            ]
          : const [],
      recurring: formatVersion >= 3
          ? [
              for (final rule in features(
                'recurring',
                FeatureRecordCodecs.recurring.fromJson,
              ))
                dangling(rule.accountId)
                    ? rule.copyWith(clearAccountId: true)
                    : rule,
            ]
          : const [],
      settings: settings,
    );
    snapshot._validate();
    return snapshot;
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'transactions': [
        for (final transaction in transactions) transaction.toJson(),
      ],
      'categories': [for (final category in categories) category.toJson()],
      'budgets': [for (final budget in budgets) budget.toJson()],
      'accounts': accounts.map(FeatureRecordCodecs.account.toJson).toList(),
      'movements': movements.map(FeatureRecordCodecs.movement.toJson).toList(),
      'debts': debts.map(FeatureRecordCodecs.debt.toJson).toList(),
      'goals': goals.map(FeatureRecordCodecs.goal.toJson).toList(),
      'recurring': recurring.map(FeatureRecordCodecs.recurring.toJson).toList(),
      'settings': settings.toJson(),
    };
  }

  BackupRestoreResult toResult(BackupImportMode mode) {
    return BackupRestoreResult(
      mode: mode,
      transactionCount: transactions.length,
      categoryCount: categories.length,
      budgetCount: budgets.length,
      accountCount: accounts.length,
      debtCount: debts.length,
      goalCount: goals.length,
      recurringCount: recurring.length,
    );
  }

  void _validate() {
    for (final (values, collection) in [
      (transactions.map(_idOf), 'transactions'),
      (categories.map(_idOf), 'categories'),
      (budgets.map(_idOf), 'budgets'),
      (accounts.map(_idOf), 'accounts'),
      (movements.map(_idOf), 'movements'),
      (debts.map(_idOf), 'debts'),
      (goals.map(_idOf), 'goals'),
      (recurring.map(_idOf), 'recurring'),
    ]) {
      _assertUnique(values: values, collection: collection);
    }

    final categoryIds = categories.map((category) => category.id).toSet();
    final accountIds = accounts.map((account) => account.id).toSet();
    void requireCategory(String id, String what) {
      if (!categoryIds.contains(id)) {
        throw BackupRestoreException(
          BackupRestoreFailureReason.validation,
          'Backup contains $what with an unknown category.',
        );
      }
    }

    void requireAccount(String? id, String what) {
      if (id != null && !accountIds.contains(id)) {
        throw BackupRestoreException(
          BackupRestoreFailureReason.validation,
          'Backup contains $what with an unknown account.',
        );
      }
    }

    for (final transaction in transactions) {
      requireCategory(transaction.categoryId, 'a transaction');
      requireAccount(transaction.accountId, 'a transaction');
    }
    for (final budget in budgets) {
      requireCategory(budget.categoryId, 'a budget');
    }
    for (final category in categories) {
      requireAccount(category.defaultAccountId, 'a category');
    }
    for (final movement in movements) {
      requireAccount(movement.fromAccountId, 'a movement');
      requireAccount(movement.toAccountId, 'a movement');
    }
    for (final debt in debts) {
      for (final entry in debt.entries) {
        requireAccount(entry.accountId, 'a debt entry');
      }
    }
    for (final rule in recurring) {
      requireCategory(rule.categoryId, 'a recurring payment');
      requireAccount(rule.accountId, 'a recurring payment');
    }
  }
}

/// Builds accounts for a v1/v2 backup: one per legacy wallet that has a
/// calibrated balance or is referenced, with the calibrated base balance as
/// opening balance (same rule as the v5 storage migration).
List<Account> _legacyAccounts({
  required Iterable<WalletBalanceModel> walletBalances,
  required Iterable<FinancialTransactionModel> transactions,
  required Iterable<CategoryModel> categories,
  required String localeCode,
}) {
  final base = <String, Money>{};
  for (final balance in walletBalances) {
    final id = switch (balance.walletType.name) {
      'cash' => LegacyAccountIds.cash,
      'instaPay' => LegacyAccountIds.instaPay,
      _ => LegacyAccountIds.vodafoneCash,
    };
    base[id] = balance.baseBalance;
  }
  final referenced = <String>{
    ...base.keys,
    for (final transaction in transactions) ?transaction.accountId,
    for (final category in categories) ?category.defaultAccountId,
  };
  final now = DateTime.now();
  var order = 0;
  return _sortById([
    for (final MapEntry(key: id, value: presetId)
        in legacyWalletPresets.entries)
      if (referenced.contains(id))
        if (accountPresetById(presetId) case final preset?)
          Account(
            id: id,
            name: preset.nameFor(localeCode),
            kind: preset.kind,
            presetId: preset.id,
            openingBalance: base[id] ?? Money.zero,
            colorValue: preset.colorValue,
            iconKey: preset.iconKey,
            sortOrder: order++,
            createdAt: now,
            updatedAt: now,
          ),
  ]);
}

List<Map<String, dynamic>> _records(
  Map<String, dynamic> json,
  String fieldName,
) {
  final value = json[fieldName];
  if (value is! List) {
    throw FormatException('Invalid or missing $fieldName.');
  }
  return [
    for (final record in value)
      if (record is Map<String, dynamic>)
        record
      else
        throw FormatException('Invalid record in $fieldName.'),
  ];
}

Map<String, dynamic> _record(Map<String, dynamic> json, String fieldName) {
  final value = json[fieldName];
  if (value is Map<String, dynamic>) {
    return value;
  }
  throw FormatException('Invalid or missing $fieldName.');
}

void _assertUnique({
  required Iterable<String> values,
  required String collection,
}) {
  final seen = <String>{};
  for (final value in values) {
    if (!seen.add(value)) {
      throw BackupRestoreException(
        BackupRestoreFailureReason.validation,
        'Backup contains duplicate IDs in $collection.',
      );
    }
  }
}

List<T> _sortById<T extends Object>(Iterable<T> records) {
  final sorted = records.toList();
  sorted.sort((left, right) => _idOf(left).compareTo(_idOf(right)));
  return List<T>.unmodifiable(sorted);
}

String _idOf(Object record) {
  return switch (record) {
    FinancialTransactionModel(:final id) => id,
    CategoryModel(:final id) => id,
    BudgetModel(:final id) => id,
    Account(:final id) => id,
    AccountMovement(:final id) => id,
    Debt(:final id) => id,
    SavingsGoal(:final id) => id,
    RecurringPayment(:final id) => id,
    _ => throw ArgumentError('Unsupported backup record type.'),
  };
}

List<T> _mergeById<T extends Object>(
  Iterable<T> current,
  Iterable<T> imported,
) {
  final records = <String, T>{
    for (final record in current) _idOf(record): record,
  };
  for (final record in imported) {
    records[_idOf(record)] = record;
  }
  return _sortById(records.values);
}
