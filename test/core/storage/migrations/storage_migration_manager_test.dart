import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:masrofy/core/storage/migrations/storage_migration_manager.dart';
import 'package:masrofy/core/storage/storage_key_store.dart';
import 'package:masrofy/core/storage/storage_quarantine_store.dart';
import 'package:masrofy/core/storage/storage_schema.dart';
import 'package:masrofy/data/models/category_model.dart';
import 'package:masrofy/data/models/financial_transaction_model.dart';
import 'package:masrofy/data/models/wallet_balance_model.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/category.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/entities/wallet_type.dart';
import 'package:masrofy/domain/value_objects/money.dart';

void main() {
  group('StorageMigrationManager', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('masrofy_migration');
      Hive.init(tempDir.path);
      await Hive.openBox<String>(StorageSchema.metadataBoxName);
      await Hive.openBox<String>(StorageSchema.legacyQuarantineBoxName);
      await Hive.openBox<String>(StorageSchema.legacyCategoriesBoxName);
      await Hive.openBox<String>(StorageSchema.legacyTransactionsBoxName);
      await Hive.openBox<String>(StorageSchema.legacySettingsBoxName);
      await Hive.openBox<String>(StorageSchema.legacyWalletBalancesBoxName);
    });

    tearDown(() async {
      await Hive.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'migrates valid legacy records and quarantines malformed ones',
      () async {
        final categories = Hive.box<String>(
          StorageSchema.legacyCategoriesBoxName,
        );
        final transactions = Hive.box<String>(
          StorageSchema.legacyTransactionsBoxName,
        );
        final settings = Hive.box<String>(StorageSchema.legacySettingsBoxName);
        final wallets = Hive.box<String>(
          StorageSchema.legacyWalletBalancesBoxName,
        );

        await categories.put(
          'expense_other',
          jsonEncode(
            CategoryModel.fromDomain(
              const Category(
                id: 'expense_other',
                type: TransactionType.expense,
                name: 'Other',
                localizationKey: null,
                iconKey: 'category',
                colorValue: 0xFF607D8B,
                sortOrder: 0,
                isDefault: true,
              ),
            ).toJson(),
          ),
        );
        await transactions.put(
          'tx-1',
          jsonEncode(
            FinancialTransactionModel(
              id: 'tx-1',
              type: TransactionType.expense,
              amount: Money.fromMajor(50),
              categoryId: 'expense_other',
              date: DateTime(2026, 7, 11),
              createdAt: DateTime(2026, 7, 11),
              updatedAt: DateTime(2026, 7, 11),
            ).toJson(),
          ),
        );
        await transactions.put(
          'broken',
          jsonEncode({
            'id': 'broken',
            'type': 'expense',
            'amount': 10,
            'categoryId': 'expense_other',
            'date': 'invalid-date',
            'createdAt': '2026-07-11T00:00:00.000',
            'updatedAt': '2026-07-11T00:00:00.000',
          }),
        );
        await settings.put('locale', 'ar');
        await wallets.put(
          'cash',
          jsonEncode(
            WalletBalanceModel(
              walletType: WalletType.cash,
              baseBalance: Money.fromMajor(100),
              updatedAt: DateTime(2026, 7, 11),
            ).toJson(),
          ),
        );

        final manager = StorageMigrationManager(
          encryptionService: StorageEncryptionService(
            InMemoryStorageKeyStore(),
          ),
          quarantineStore: StorageQuarantineStore(
            await Hive.openBox<String>(
              StorageSchema.quarantineBoxName,
              encryptionCipher: HiveAesCipher(
                await StorageEncryptionService(
                  InMemoryStorageKeyStore(),
                ).readOrCreateKeyBytes(),
              ),
            ),
          ),
          metadataBox: Hive.box<String>(StorageSchema.metadataBoxName),
          legacyQuarantineBox: Hive.box<String>(
            StorageSchema.legacyQuarantineBoxName,
          ),
          encryptedDataExists: false,
        );

        final result = await manager.migrate();

        expect(result.success, isTrue);
        expect(result.storedSchemaVersion, StorageSchema.currentVersion);
        expect(result.appliedMigrations, isNotEmpty);
        expect(result.quarantinedRecordCount, 1);
        expect(Hive.box<String>(StorageSchema.transactionsBoxName).length, 1);
        expect(Hive.box<String>(StorageSchema.quarantineBoxName).length, 1);
        final quarantineJson =
            jsonDecode(
                  Hive.box<String>(
                    StorageSchema.quarantineBoxName,
                  ).values.single,
                )
                as Map<String, Object?>;
        expect(quarantineJson, isNot(contains('rawValue')));
        expect(quarantineJson['errorCategory'], 'formatException');
      },
    );

    test('v4 rewrites floating-point amounts as integer piasters', () async {
      final keyStore = InMemoryStorageKeyStore();
      final encryptionService = StorageEncryptionService(keyStore);
      final cipher = HiveAesCipher(
        await encryptionService.readOrCreateKeyBytes(),
      );
      await Hive.box<String>(
        StorageSchema.metadataBoxName,
      ).put('schemaVersion', '3');
      final transactions = await Hive.openBox<String>(
        StorageSchema.transactionsBoxName,
        encryptionCipher: cipher,
      );
      final budgets = await Hive.openBox<String>(
        StorageSchema.budgetsBoxName,
        encryptionCipher: cipher,
      );
      final wallets = await Hive.openBox<String>(
        StorageSchema.walletBalancesBoxName,
        encryptionCipher: cipher,
      );
      await transactions.put(
        'tx-1',
        jsonEncode({
          'id': 'tx-1',
          'type': 'expense',
          'amount': 0.1 + 0.2,
          'categoryId': 'expense_other',
          'date': '2026-07-11T00:00:00.000',
          'wallet': 'vodafoneCash',
        }),
      );
      await budgets.put(
        'b-1',
        jsonEncode({
          'id': 'b-1',
          'categoryId': 'expense_other',
          'amount': 1500.5,
          'month': 7,
          'year': 2026,
          'createdAt': '2026-07-01T00:00:00.000',
          'updatedAt': '2026-07-01T00:00:00.000',
        }),
      );
      await wallets.put(
        'cash',
        jsonEncode({
          'walletType': 'cash',
          'baseBalance': -20.25,
          'updatedAt': '2026-07-01T00:00:00.000',
        }),
      );

      final manager = StorageMigrationManager(
        encryptionService: encryptionService,
        quarantineStore: StorageQuarantineStore(
          await Hive.openBox<String>(
            StorageSchema.quarantineBoxName,
            encryptionCipher: cipher,
          ),
        ),
        metadataBox: Hive.box<String>(StorageSchema.metadataBoxName),
        legacyQuarantineBox: Hive.box<String>(
          StorageSchema.legacyQuarantineBoxName,
        ),
        encryptedDataExists: true,
      );

      final result = await manager.migrate();

      expect(result.success, isTrue);
      expect(result.appliedMigrations, ['money-minor-units-v4', 'accounts-v5']);
      expect(result.storedSchemaVersion, 5);
      Map<String, dynamic> raw(Box<String> box, String key) =>
          jsonDecode(box.get(key)!) as Map<String, dynamic>;
      expect(raw(transactions, 'tx-1'), containsPair('amountMinor', 30));
      expect(raw(transactions, 'tx-1'), isNot(contains('amount')));
      expect(raw(budgets, 'b-1'), containsPair('amountMinor', 150050));
      expect(raw(wallets, 'cash'), containsPair('baseBalanceMinor', -2025));
      // Regression: the v4 rewrite already turned `wallet` into `accountId`
      // before v5 ran; the referenced wallet must still get its account.
      final accounts = Hive.box<String>(StorageSchema.accountsBoxName);
      expect(accounts.keys.toSet(), {
        LegacyAccountIds.cash,
        LegacyAccountIds.vodafoneCash,
      });
      expect(
        raw(accounts, LegacyAccountIds.cash)['openingBalanceMinor'],
        -2025,
      );
      expect(
        raw(transactions, 'tx-1'),
        containsPair('accountId', LegacyAccountIds.vodafoneCash),
      );
    });

    test(
      'v5 turns wallets into accounts with identical balances',
      () async {
        final encryptionService = StorageEncryptionService(
          InMemoryStorageKeyStore(),
        );
        final cipher = HiveAesCipher(
          await encryptionService.readOrCreateKeyBytes(),
        );
        await Hive.box<String>(
          StorageSchema.metadataBoxName,
        ).put('schemaVersion', '4');
        Future<Box<String>> open(String name) =>
            Hive.openBox<String>(name, encryptionCipher: cipher);
        final transactions = await open(StorageSchema.transactionsBoxName);
        final categories = await open(StorageSchema.categoriesBoxName);
        final wallets = await open(StorageSchema.walletBalancesBoxName);
        final settings = await open(StorageSchema.settingsBoxName);
        await settings.put('locale', 'en');
        await transactions.put(
          'tx-cash',
          jsonEncode({
            'id': 'tx-cash',
            'type': 'expense',
            'amountMinor': 1500,
            'categoryId': 'expense_other',
            'date': '2026-07-11T00:00:00.000',
            'wallet': 'cash',
          }),
        );
        await transactions.put(
          'tx-none',
          jsonEncode({
            'id': 'tx-none',
            'type': 'income',
            'amountMinor': 900,
            'categoryId': 'income_other',
            'date': '2026-07-11T00:00:00.000',
            'wallet': null,
          }),
        );
        await categories.put(
          'expense_other',
          jsonEncode({
            'id': 'expense_other',
            'type': 'expense',
            'name': 'Other',
            'defaultWallet': 'vodafoneCash',
          }),
        );
        await wallets.put(
          'instaPay',
          jsonEncode({
            'walletType': 'instaPay',
            'baseBalanceMinor': 125075,
            'updatedAt': '2026-07-01T00:00:00.000',
          }),
        );

        final manager = StorageMigrationManager(
          encryptionService: encryptionService,
          quarantineStore: StorageQuarantineStore(
            await open(StorageSchema.quarantineBoxName),
          ),
          metadataBox: Hive.box<String>(StorageSchema.metadataBoxName),
          legacyQuarantineBox: Hive.box<String>(
            StorageSchema.legacyQuarantineBoxName,
          ),
          encryptedDataExists: true,
        );

        final result = await manager.migrate();

        expect(result.success, isTrue);
        expect(result.appliedMigrations, ['accounts-v5']);
        expect(result.storedSchemaVersion, 5);
        expect(result.quarantinedRecordCount, 0);
        Map<String, dynamic> raw(Box<String> box, String key) =>
            jsonDecode(box.get(key)!) as Map<String, dynamic>;
        final accounts = Hive.box<String>(StorageSchema.accountsBoxName);
        expect(accounts.keys.toSet(), {
          LegacyAccountIds.cash,
          LegacyAccountIds.instaPay,
          LegacyAccountIds.vodafoneCash,
        });
        expect(raw(accounts, LegacyAccountIds.instaPay), {
          ...raw(accounts, LegacyAccountIds.instaPay),
          'name': 'InstaPay',
          'kind': 'bank',
          'openingBalanceMinor': 125075,
        });
        expect(
          raw(accounts, LegacyAccountIds.cash)['openingBalanceMinor'],
          0,
        );
        expect(
          raw(transactions, 'tx-cash'),
          containsPair('accountId', LegacyAccountIds.cash),
        );
        expect(raw(transactions, 'tx-cash'), isNot(contains('wallet')));
        expect(raw(transactions, 'tx-none')['accountId'], isNull);
        expect(
          raw(categories, 'expense_other'),
          containsPair('defaultAccountId', LegacyAccountIds.vodafoneCash),
        );
        // The legacy box is kept untouched for rollback.
        expect(wallets.length, 1);

        // Re-running is a no-op and does not duplicate accounts.
        await Hive.box<String>(
          StorageSchema.metadataBoxName,
        ).put('schemaVersion', '4');
        final rerun = await manager.migrate();
        expect(rerun.success, isTrue);
        expect(accounts.length, 3);
      },
    );

    test('is idempotent when migration is rerun', () async {
      final encryptionService = StorageEncryptionService(
        InMemoryStorageKeyStore(),
      );
      final quarantineBox = await Hive.openBox<String>(
        StorageSchema.quarantineBoxName,
        encryptionCipher: HiveAesCipher(
          await encryptionService.readOrCreateKeyBytes(),
        ),
      );
      final manager = StorageMigrationManager(
        encryptionService: encryptionService,
        quarantineStore: StorageQuarantineStore(quarantineBox),
        metadataBox: Hive.box<String>(StorageSchema.metadataBoxName),
        legacyQuarantineBox: Hive.box<String>(
          StorageSchema.legacyQuarantineBoxName,
        ),
        encryptedDataExists: false,
      );

      final first = await manager.migrate();
      final second = await manager.migrate();

      expect(first.success, isTrue);
      expect(second.success, isTrue);
      expect(second.appliedMigrations, isEmpty);
    });
  });
}
