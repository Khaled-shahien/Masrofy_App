import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/export/export_file_namer.dart';
import 'package:masrofy/core/settings/app_settings_store.dart';
import 'package:masrofy/data/backup/backup_encryption.dart';
import 'package:masrofy/data/backup/backup_restore_service.dart';
import 'package:masrofy/data/datasources/budgets/budget_local_data_source.dart';
import 'package:masrofy/data/datasources/categories/category_local_data_source.dart';
import 'package:masrofy/data/datasources/record_store/hive_record_store.dart';
import 'package:masrofy/data/datasources/transactions/transaction_local_data_source.dart';
import 'package:masrofy/data/datasources/wallets/wallet_balance_local_data_source.dart';
import 'package:masrofy/data/models/budget_model.dart';
import 'package:masrofy/data/models/category_model.dart';
import 'package:masrofy/data/models/financial_transaction_model.dart';
import 'package:masrofy/data/models/wallet_balance_model.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/account_movement.dart';
import 'package:masrofy/domain/entities/budget.dart';
import 'package:masrofy/domain/entities/category.dart';
import 'package:masrofy/domain/entities/debt.dart';
import 'package:masrofy/domain/entities/recurring_payment.dart';
import 'package:masrofy/domain/entities/savings_goal.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/entities/wallet_type.dart';
import 'package:masrofy/domain/repositories/record_store.dart';
import 'package:masrofy/domain/value_objects/money.dart';

void main() {
  test('builds a complete v3 backup with safe settings', () async {
    final store = InMemoryAppSettingsStore();
    await store.saveLocaleCode('en');
    await store.saveThemeMode(ThemeMode.dark);
    final service = _Fixture().service(settingsStore: store);

    final file = await service.buildBackupFile();
    final backup = _decode(file.bytes);

    expect(file.fileName, 'masrofy_backup_20260712_0905.json');
    expect(backup['backupFormatVersion'], 3);
    expect(backup['schemaVersion'], 5);
    expect(backup['createdAt'], '2026-07-12T09:05:00.000');
    final data = _data(backup);
    expect(data['transactions'], hasLength(1));
    expect(data['categories'], hasLength(1));
    expect(data['budgets'], hasLength(1));
    expect(data['accounts'], hasLength(2));
    expect(data['movements'], hasLength(1));
    expect(data['debts'], hasLength(1));
    expect(data['goals'], hasLength(1));
    expect(data['recurring'], hasLength(1));
    expect(data.containsKey('walletBalances'), isFalse);
    expect(data['settings'], {
      'localeCode': 'en',
      'themeMode': 'dark',
      'hideFinancialAmounts': false,
      'onboardingCompleted': false,
    });
    expect(jsonEncode(backup), isNot(contains('pin')));
    expect(jsonEncode(backup), isNot(contains('encryption')));
  });

  test('replace restore swaps every collection and settings', () async {
    final sourceStore = InMemoryAppSettingsStore();
    await sourceStore.saveLocaleCode('en');
    await sourceStore.saveThemeMode(ThemeMode.dark);
    final backup = await _Fixture()
        .service(
          settingsStore: sourceStore,
        )
        .buildBackupFile();

    final target = _Fixture(
      transactions: [_transaction(id: 'old-tx', categoryId: 'old-category')],
      categories: [_category(id: 'old-category', name: 'Old')],
      budgets: const [],
      accounts: [_account(id: 'old-account')],
      movements: const [],
      debts: const [],
      goals: const [],
      recurring: const [],
    );
    final store = InMemoryAppSettingsStore();
    await store.saveLocaleCode('ar');

    final result = await target
        .service(settingsStore: store)
        .restoreBackupBytes(backup.bytes, mode: BackupImportMode.replace);

    expect(result.mode, BackupImportMode.replace);
    expect(result.accountCount, 2);
    expect((await target.transactions.getTransactions()).single.id, 'tx-1');
    expect((await target.categories.getCategories()).single.id, 'food');
    expect((await target.budgets.getBudgets()).single.id, 'budget-1');
    expect((await target.accounts.getAll()).map((a) => a.id), {
      LegacyAccountIds.cash,
      'bank',
    });
    expect((await target.movements.getAll()).single.id, 'move-1');
    expect((await target.debts.getAll()).single.entries, hasLength(2));
    expect((await target.goals.getAll()).single.saved, Money.fromMajor(300));
    expect((await target.recurring.getAll()).single.title, 'Internet');
    expect(store.localeCode, 'en');
    expect(store.themeMode, ThemeMode.dark);
  });

  test('a money circle keeps its turns through a backup', () async {
    // The pot was collected early, so more came out than was paid in; a
    // plain debt could never look like that.
    final day = DateTime(2026, 7);
    final circle = Debt(
      id: 'circle-1',
      personName: 'Family',
      direction: DebtDirection.owedToMe,
      circle: MoneyCircle(
        installment: Money.fromMajor(1000),
        turnCount: 10,
        myTurn: 1,
        startDate: day,
      ),
      entries: [
        DebtEntry(
          id: 'turn-1',
          kind: DebtEntryKind.principal,
          amount: Money.fromMajor(1000),
          date: day,
        ),
        DebtEntry(
          id: 'pot',
          kind: DebtEntryKind.repayment,
          amount: Money.fromMajor(10000),
          date: day,
        ),
      ],
      createdAt: day,
      updatedAt: day,
    );
    final backup = await _Fixture(debts: [circle]).service().buildBackupFile();
    for (final mode in BackupImportMode.values) {
      final target = _Fixture(debts: const []);
      await target.service().restoreBackupBytes(backup.bytes, mode: mode);
      expect((await target.debts.getAll()).single, circle);
    }
  });

  test('newer fields survive a backup round trip unchanged', () async {
    // Refunds, split parts, receipt links and weekly/custom budgets were
    // added after format v3; they ride along as optional keys.
    final split = [
      for (final (i, minor) in [(0, 700), (1, 300)])
        FinancialTransactionModel(
          id: 'split_g_p$i',
          type: TransactionType.expense,
          amount: Money.minor(minor),
          categoryId: 'food',
          date: _date,
          accountId: LegacyAccountIds.cash,
          splitGroupId: 'split_g',
          receiptId: 'rcpt_00112233445566778899aabbccddeeff',
          createdAt: _date,
          updatedAt: _date,
        ),
    ];
    final refund = FinancialTransactionModel(
      id: 'refund-1',
      type: TransactionType.expense,
      amount: const Money.minor(150),
      categoryId: 'food',
      date: _date,
      isRefund: true,
      createdAt: _date,
      updatedAt: _date,
    );
    final weekly = BudgetModel(
      id: 'weekly-1',
      categoryId: 'food',
      amount: Money.fromMajor(400),
      month: 7,
      year: 2026,
      cadence: BudgetCadence.weekly,
      startDate: DateTime(2026, 7, 4),
      createdAt: _date,
      updatedAt: _date,
    );
    final custom = BudgetModel(
      id: 'custom-1',
      categoryId: 'food',
      amount: Money.fromMajor(3000),
      month: 7,
      year: 2026,
      cadence: BudgetCadence.custom,
      startDate: DateTime(2026, 7, 20),
      endDate: DateTime(2026, 8, 3),
      createdAt: _date,
      updatedAt: _date,
    );
    final source = _Fixture(
      transactions: [...split, refund],
      budgets: [_budget(), weekly, custom],
    );
    final backup = await source.service().buildBackupFile(
      passphrase: 'round-trip-1',
    );

    final target = _Fixture(transactions: const [], budgets: const []);
    await target.service().restoreBackupBytes(
      backup.bytes,
      mode: BackupImportMode.replace,
      passphrase: 'round-trip-1',
    );

    final restored = {
      for (final t in await target.transactions.getTransactions())
        t.id: t.toDomain(),
    };
    for (final model in [...split, refund]) {
      expect(restored[model.id], model.toDomain(), reason: model.id);
    }
    final budgets = {
      for (final b in await target.budgets.getBudgets()) b.id: b.toDomain(),
    };
    expect(budgets['weekly-1'], weekly.toDomain());
    expect(budgets['custom-1'], custom.toDomain());
  });

  test('merge restore deduplicates by ID and imported records win', () async {
    final backup = await _Fixture(
      transactions: [
        _transaction(amount: Money.fromMajor(99)),
        _transaction(id: 'tx-2'),
      ],
    ).service().buildBackupFile();
    final target = _Fixture(
      transactions: [
        _transaction(amount: Money.fromMajor(10)),
        _transaction(id: 'local-only'),
      ],
    );

    final result = await target.service().restoreBackupBytes(
      backup.bytes,
      mode: BackupImportMode.merge,
    );

    final transactions = await target.transactions.getTransactions();
    expect(result.transactionCount, 3);
    expect(transactions.map((transaction) => transaction.id), {
      'tx-1',
      'tx-2',
      'local-only',
    });
    expect(
      transactions
          .singleWhere((transaction) => transaction.id == 'tx-1')
          .amount,
      Money.fromMajor(99),
    );
  });

  test('rejects duplicate IDs without changing existing data', () async {
    final target = _Fixture(transactions: [_transaction(id: 'existing')]);
    final backup = _decode(
      (await _Fixture().service().buildBackupFile()).bytes,
    );
    final records = _data(backup)['transactions'] as List<dynamic>;
    records.add(records.first);

    await expectLater(
      target.service().restoreBackupBytes(
        _encode(backup),
        mode: BackupImportMode.merge,
      ),
      throwsA(_reason(BackupRestoreFailureReason.validation)),
    );
    expect(
      (await target.transactions.getTransactions()).single.id,
      'existing',
    );
  });

  test('rejects references to unknown accounts', () async {
    final backup = _decode(
      (await _Fixture().service().buildBackupFile()).bytes,
    );
    final movement =
        (_data(backup)['movements'] as List<dynamic>).single
            as Map<String, dynamic>;
    movement['toAccountId'] = 'ghost';

    await expectLater(
      _Fixture().service().restoreBackupBytes(
        _encode(backup),
        mode: BackupImportMode.replace,
      ),
      throwsA(_reason(BackupRestoreFailureReason.validation)),
    );
  });

  test(
    'clears optional pointers to deleted accounts instead of failing',
    () async {
      final backup = _decode(
        (await _Fixture().service().buildBackupFile()).bytes,
      );
      final data = _data(backup);
      ((data['categories'] as List).single as Map)['defaultAccountId'] = 'gone';
      ((data['goals'] as List).single as Map)['linkedAccountId'] = 'gone';
      ((data['recurring'] as List).single as Map)['accountId'] = 'gone';
      final target = _Fixture();

      await target.service().restoreBackupBytes(
        _encode(backup),
        mode: BackupImportMode.replace,
      );

      expect(
        (await target.categories.getCategories()).single.defaultAccountId,
        isNull,
      );
      expect((await target.goals.getAll()).single.linkedAccountId, isNull);
      expect((await target.recurring.getAll()).single.accountId, isNull);
    },
  );

  test('encrypted backups restore only with the right passphrase', () async {
    final file = await _Fixture().service().buildBackupFile(
      passphrase: 'correct horse',
    );
    expect(BackupRestoreService.isEncrypted(file.bytes), isTrue);
    expect(utf8.decode(file.bytes), isNot(contains('Internet')));

    final target = _Fixture(transactions: [_transaction(id: 'existing')]);
    final service = target.service();
    await expectLater(
      service.restoreBackupBytes(file.bytes, mode: BackupImportMode.replace),
      throwsA(_reason(BackupRestoreFailureReason.passphraseRequired)),
    );
    await expectLater(
      service.restoreBackupBytes(
        file.bytes,
        mode: BackupImportMode.replace,
        passphrase: 'wrong horse',
      ),
      throwsA(_reason(BackupRestoreFailureReason.wrongPassphrase)),
    );
    expect(
      (await target.transactions.getTransactions()).single.id,
      'existing',
      reason: 'failed attempts write nothing',
    );

    final result = await service.restoreBackupBytes(
      file.bytes,
      mode: BackupImportMode.replace,
      passphrase: 'correct horse',
    );
    expect(result.recurringCount, 1);
    expect((await target.transactions.getTransactions()).single.id, 'tx-1');
  });

  test('rejects unsupported and corrupted backup files', () async {
    final service = _Fixture().service();
    final backup = _decode((await service.buildBackupFile()).bytes)
      ..['backupFormatVersion'] = 999;

    await expectLater(
      service.restoreBackupBytes(_encode(backup), mode: BackupImportMode.merge),
      throwsA(_reason(BackupRestoreFailureReason.unsupportedVersion)),
    );
    await expectLater(
      service.restoreBackupBytes(
        Uint8List.fromList(utf8.encode('{broken')),
        mode: BackupImportMode.merge,
      ),
      throwsA(_reason(BackupRestoreFailureReason.malformed)),
    );
  });

  test('rejects backups written by a newer storage schema', () async {
    final service = _Fixture().service();
    final backup = _decode((await service.buildBackupFile()).bytes)
      ..['schemaVersion'] = 99;

    await expectLater(
      service.restoreBackupBytes(_encode(backup), mode: BackupImportMode.merge),
      throwsA(_reason(BackupRestoreFailureReason.unsupportedVersion)),
    );
  });

  test(
    'restores v1 backups: double amounts and wallet balances become accounts',
    () async {
      final target = _Fixture();
      final backup = _legacyBackup(formatVersion: 1, schemaVersion: 3)
        ..update('data', (data) {
          final map = data as Map<String, dynamic>;
          final tx = (map['transactions'] as List).single as Map;
          tx
            ..remove('amountMinor')
            ..['amount'] = 12.35;
          final wallet = (map['walletBalances'] as List).single as Map;
          wallet
            ..remove('baseBalanceMinor')
            ..['baseBalance'] = 100.1;
          return map;
        });

      await target.service().restoreBackupBytes(
        _encode(backup),
        mode: BackupImportMode.replace,
      );

      final transaction = (await target.transactions.getTransactions()).single;
      expect(transaction.amount, const Money.minor(1235));
      expect(transaction.accountId, LegacyAccountIds.vodafoneCash);
      final accounts = await target.accounts.getAll();
      expect(accounts.single.id, LegacyAccountIds.vodafoneCash);
      expect(accounts.single.openingBalance, const Money.minor(10010));
      expect(accounts.single.name, 'فودافون كاش');
      expect(await target.movements.getAll(), isEmpty);
    },
  );

  test('restores v2 backups with accounts for referenced wallets', () async {
    final target = _Fixture();
    final backup = _legacyBackup(formatVersion: 2, schemaVersion: 4);

    await target.service().restoreBackupBytes(
      _encode(backup),
      mode: BackupImportMode.replace,
    );

    final accounts = await target.accounts.getAll();
    expect(accounts.single.id, LegacyAccountIds.vodafoneCash);
    expect(accounts.single.openingBalance, Money.fromMajor(500));
  });

  test('rejects partial records before touching existing data', () async {
    final target = _Fixture(transactions: [_transaction(id: 'existing')]);
    final backup = _decode(
      (await _Fixture().service().buildBackupFile()).bytes,
    );
    ((_data(backup)['budgets'] as List<dynamic>).first as Map<String, dynamic>)
        .remove('createdAt');

    await expectLater(
      target.service().restoreBackupBytes(
        _encode(backup),
        mode: BackupImportMode.merge,
      ),
      throwsA(isA<BackupRestoreException>()),
    );
    expect(
      (await target.transactions.getTransactions()).single.id,
      'existing',
    );
  });

  test('rolls back previous state when a write fails during restore', () async {
    final target = _Fixture(
      transactions: [_transaction(id: 'existing', categoryId: 'existing-c')],
      categories: [_category(id: 'existing-c')],
      budgets: [_budget(id: 'existing-budget', categoryId: 'existing-c')],
      accounts: [_account(id: 'existing-account')],
    );
    final failingGoals = _FailingGoalStore();
    final store = InMemoryAppSettingsStore();
    await store.saveLocaleCode('en');
    final backup = await _Fixture().service().buildBackupFile();

    await expectLater(
      target
          .service(settingsStore: store, goals: failingGoals)
          .restoreBackupBytes(backup.bytes, mode: BackupImportMode.replace),
      throwsA(_reason(BackupRestoreFailureReason.writeFailure)),
    );

    expect((await target.transactions.getTransactions()).single.id, 'existing');
    expect((await target.categories.getCategories()).single.id, 'existing-c');
    expect((await target.budgets.getBudgets()).single.id, 'existing-budget');
    expect(
      (await target.accounts.getAll()).single.id,
      'existing-account',
    );
    expect(store.localeCode, 'en');
  });

  test(
    'deleteAllLocalData clears everything and restores defaults',
    () async {
      final fixture = _Fixture();
      final wallets = InMemoryWalletBalanceLocalDataSource([
        WalletBalanceModel(
          walletType: WalletType.cash,
          baseBalance: Money.fromMajor(1),
          updatedAt: DateTime(2026),
        ),
      ]);
      final store = InMemoryAppSettingsStore();
      await store.saveLocaleCode('en');
      await store.saveThemeMode(ThemeMode.dark);
      final service = fixture.service(
        settingsStore: store,
        wallets: wallets,
        resetCategories: [_category(id: 'default', name: 'Default')],
        resetAccounts: [_account(id: LegacyAccountIds.cash)],
      );

      await service.deleteAllLocalData();

      expect(await fixture.transactions.getTransactions(), isEmpty);
      expect((await fixture.categories.getCategories()).single.id, 'default');
      expect(await fixture.budgets.getBudgets(), isEmpty);
      expect(
        (await fixture.accounts.getAll()).single.id,
        LegacyAccountIds.cash,
      );
      expect(await fixture.movements.getAll(), isEmpty);
      expect(await fixture.debts.getAll(), isEmpty);
      expect(await fixture.goals.getAll(), isEmpty);
      expect(await fixture.recurring.getAll(), isEmpty);
      expect(await wallets.getWalletBalances(), isEmpty);
      expect(store.localeCode, 'ar');
      expect(store.themeMode, ThemeMode.system);
    },
  );
}

Matcher _reason(BackupRestoreFailureReason reason) =>
    isA<BackupRestoreException>().having(
      (error) => error.reason,
      'reason',
      reason,
    );

/// A v1/v2 style backup: one Vodafone Cash transaction and its wallet.
Map<String, dynamic> _legacyBackup({
  required int formatVersion,
  required int schemaVersion,
}) {
  return <String, dynamic>{
    'backupFormatVersion': formatVersion,
    'schemaVersion': schemaVersion,
    'createdAt': '2026-07-12T09:05:00.000',
    'data': <String, dynamic>{
      'transactions': [
        <String, dynamic>{
          'id': 'tx-1',
          'type': 'expense',
          'amountMinor': 2500,
          'categoryId': 'food',
          'date': '2026-07-10T00:00:00.000',
          'wallet': 'vodafoneCash',
          'createdAt': '2026-07-10T00:00:00.000',
          'updatedAt': '2026-07-10T00:00:00.000',
        },
      ],
      'categories': [_category().toJson()],
      'budgets': <Object>[],
      'walletBalances': [
        <String, dynamic>{
          'walletType': 'vodafoneCash',
          'baseBalanceMinor': 50000,
          'updatedAt': '2026-07-01T00:00:00.000',
        },
      ],
      'settings': <String, dynamic>{
        'localeCode': 'ar',
        'themeMode': 'system',
        'hideFinancialAmounts': false,
        'onboardingCompleted': true,
      },
    },
  };
}

class _Fixture {
  _Fixture({
    List<FinancialTransactionModel>? transactions,
    List<CategoryModel>? categories,
    List<BudgetModel>? budgets,
    List<Account>? accounts,
    List<AccountMovement>? movements,
    List<Debt>? debts,
    List<SavingsGoal>? goals,
    List<RecurringPayment>? recurring,
  }) : transactions = InMemoryTransactionLocalDataSource(
         transactions ?? [_transaction()],
       ),
       categories = InMemoryCategoryLocalDataSource(
         categories ?? [_category()],
       ),
       budgets = InMemoryBudgetLocalDataSource(budgets ?? [_budget()]),
       accounts = InMemoryRecordStore<Account>(
         (a) => a.id,
         accounts ??
             [_account(id: LegacyAccountIds.cash), _account(id: 'bank')],
       ),
       movements = InMemoryRecordStore<AccountMovement>(
         (m) => m.id,
         movements ?? [_movement()],
       ),
       debts = InMemoryRecordStore<Debt>((d) => d.id, debts ?? [_debt()]),
       goals = InMemoryRecordStore<SavingsGoal>(
         (g) => g.id,
         goals ?? [_goal()],
       ),
       recurring = InMemoryRecordStore<RecurringPayment>(
         (r) => r.id,
         recurring ?? [_recurring()],
       );

  final InMemoryTransactionLocalDataSource transactions;
  final InMemoryCategoryLocalDataSource categories;
  final InMemoryBudgetLocalDataSource budgets;
  final InMemoryRecordStore<Account> accounts;
  final InMemoryRecordStore<AccountMovement> movements;
  final InMemoryRecordStore<Debt> debts;
  final InMemoryRecordStore<SavingsGoal> goals;
  final InMemoryRecordStore<RecurringPayment> recurring;

  BackupRestoreService service({
    AppSettingsStore? settingsStore,
    WalletBalanceLocalDataSource? wallets,
    RecordStore<SavingsGoal>? goals,
    Iterable<CategoryModel> resetCategories = const [],
    Iterable<Account> resetAccounts = const [],
  }) {
    return BackupRestoreService(
      transactionDataSource: transactions,
      categoryDataSource: categories,
      budgetDataSource: budgets,
      walletBalanceDataSource:
          wallets ?? InMemoryWalletBalanceLocalDataSource(),
      settingsStore: settingsStore ?? InMemoryAppSettingsStore(),
      features: BackupFeatureStores(
        accounts: accounts,
        movements: movements,
        debts: debts,
        goals: goals ?? this.goals,
        recurring: recurring,
      ),
      resetCategories: resetCategories,
      resetAccounts: resetAccounts,
      encryption: BackupEncryption(iterations: BackupEncryption.minIterations),
      now: () => DateTime(2026, 7, 12, 9, 5),
      namer: const _FixedBackupNamer(),
    );
  }
}

/// Fails the first replace (during restore) and works afterwards (rollback).
class _FailingGoalStore extends InMemoryRecordStore<SavingsGoal> {
  _FailingGoalStore() : super((g) => g.id);

  bool _failNext = true;

  @override
  Future<void> replaceAll(Iterable<SavingsGoal> records) {
    if (_failNext) {
      _failNext = false;
      throw StateError('disk full');
    }
    return super.replaceAll(records);
  }
}

Map<String, dynamic> _decode(Uint8List bytes) {
  return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
}

Uint8List _encode(Map<String, dynamic> json) {
  return Uint8List.fromList(utf8.encode(jsonEncode(json)));
}

Map<String, dynamic> _data(Map<String, dynamic> backup) {
  return backup['data'] as Map<String, dynamic>;
}

final _date = DateTime(2026, 7, 10);

CategoryModel _category({String id = 'food', String name = 'Food'}) {
  return CategoryModel.fromDomain(
    Category(
      id: id,
      type: TransactionType.expense,
      name: name,
      localizationKey: null,
      iconKey: 'restaurant',
      colorValue: 0xFF2A9D8F,
      sortOrder: 0,
    ),
  );
}

FinancialTransactionModel _transaction({
  String id = 'tx-1',
  String categoryId = 'food',
  Money amount = const Money.minor(2500),
}) {
  return FinancialTransactionModel(
    id: id,
    type: TransactionType.expense,
    amount: amount,
    categoryId: categoryId,
    date: _date,
    createdAt: _date,
    updatedAt: _date,
  );
}

BudgetModel _budget({String id = 'budget-1', String categoryId = 'food'}) {
  return BudgetModel(
    id: id,
    categoryId: categoryId,
    amount: Money.fromMajor(500),
    month: 7,
    year: 2026,
    createdAt: DateTime(2026, 7),
    updatedAt: DateTime(2026, 7),
  );
}

Account _account({required String id}) {
  return Account(
    id: id,
    name: id,
    kind: AccountKind.cash,
    openingBalance: Money.fromMajor(100),
    colorValue: 0xFF2A9D8F,
    iconKey: 'payments',
    createdAt: _date,
    updatedAt: _date,
  );
}

AccountMovement _movement() {
  return AccountMovement(
    id: 'move-1',
    kind: MovementKind.transfer,
    amount: Money.fromMajor(50),
    fromAccountId: LegacyAccountIds.cash,
    toAccountId: 'bank',
    date: _date,
    createdAt: _date,
    updatedAt: _date,
  );
}

Debt _debt() {
  return Debt(
    id: 'debt-1',
    personName: 'Ahmed',
    direction: DebtDirection.owedToMe,
    entries: [
      DebtEntry(
        id: 'e1',
        kind: DebtEntryKind.principal,
        amount: Money.fromMajor(200),
        date: _date,
        accountId: LegacyAccountIds.cash,
      ),
      DebtEntry(
        id: 'e2',
        kind: DebtEntryKind.repayment,
        amount: Money.fromMajor(50),
        date: _date,
      ),
    ],
    createdAt: _date,
    updatedAt: _date,
  );
}

SavingsGoal _goal() {
  return SavingsGoal(
    id: 'goal-1',
    name: 'Phone',
    target: Money.fromMajor(1000),
    iconKey: 'phone',
    colorValue: 0xFF1565C0,
    entries: [GoalEntry(id: 'g1', amount: Money.fromMajor(300), date: _date)],
    createdAt: _date,
    updatedAt: _date,
  );
}

RecurringPayment _recurring() {
  return RecurringPayment(
    id: 'rec-1',
    title: 'Internet',
    type: TransactionType.expense,
    amount: Money.fromMajor(250),
    categoryId: 'food',
    accountId: 'bank',
    frequency: RecurrenceFrequency.monthly,
    startDate: DateTime(2026, 7),
    createdAt: _date,
    updatedAt: _date,
  );
}

class _FixedBackupNamer extends ExportFileNamer {
  const _FixedBackupNamer();

  @override
  String backupJson() => 'masrofy_backup_20260712_0905.json';
}
