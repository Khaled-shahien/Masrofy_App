import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/diagnostics/app_logger.dart';
import 'package:masrofy/core/security/biometric_authentication_service.dart';
import 'package:masrofy/core/security/secure_value_store.dart';
import 'package:masrofy/core/settings/app_settings_store.dart';
import 'package:masrofy/core/settings/backup_history_store.dart';
import 'package:masrofy/data/backup/backup_file_picker.dart';
import 'package:masrofy/data/backup/backup_restore_service.dart';
import 'package:masrofy/data/export/data_export_service.dart';
import 'package:masrofy/di/service_locator.dart';
import 'package:masrofy/domain/entities/exported_file.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/repositories/category_repository.dart';
import 'package:masrofy/domain/repositories/transaction_repository.dart';
import 'package:masrofy/domain/usecases/reports/build_report.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/presentation/data_management/data_management_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DataManagementController controller;
  late TransactionRepository transactions;

  setUp(() async {
    serviceLocator
      ..registerSingleton<SecureValueStore>(InMemorySecureValueStore())
      ..registerSingleton<BiometricAuthenticationService>(
        InMemoryBiometricAuthenticationService(),
      )
      ..registerSingleton<AppSettingsStore>(InMemoryAppSettingsStore());
    await configureDependencies(
      existingInstallation: true,
      allowInMemoryStores: true,
    );
    controller = serviceLocator<DataManagementController>();
    transactions = serviceLocator<TransactionRepository>();
    await transactions.saveTransaction(
      FinancialTransaction(
        id: 'tx-1',
        type: TransactionType.expense,
        amount: const Money.minor(12550),
        categoryId: 'expense_food_drink',
        date: DateTime(2026, 7, 10),
        createdAt: DateTime(2026, 7, 10),
        updatedAt: DateTime(2026, 7, 10),
      ),
    );
  });

  tearDown(serviceLocator.reset);

  test('backup, delete-all and replace-restore round-trip exactly', () async {
    final backup = await controller.buildBackup();

    await controller.deleteAllLocalData();
    expect(await transactions.getTransactions(), isEmpty);

    final result = await controller.restore(
      backup.bytes,
      mode: BackupImportMode.replace,
    );

    expect(result.transactionCount, 1);
    final restored = await transactions.getTransactions();
    expect(restored.single.amount, const Money.minor(12550));
  });

  test('builds Excel and PDF exports from stored data', () async {
    final excel = await controller.buildTransactionsExcel(localeName: 'en');
    expect(excel.fileName, endsWith('.xlsx'));
    expect(excel.bytes, isNotEmpty);

    final pdf = await controller.buildMonthReportPdf(
      title: 'Report',
      rangeLabel: (start, end) => '$start-$end',
      localeName: 'en',
    );
    expect(pdf.fileName, endsWith('.pdf'));
    expect(utf8.decode(pdf.bytes.take(4).toList()), '%PDF');
  });

  test('diagnostics export contains no financial data', () async {
    AppLogger.instance = AppLogger(debugPrintEnabled: false)
      ..error(
        'transactions',
        const FormatException('125.50 expense_food note'),
        context: 'save failed for 125.50',
      );

    final file = controller.buildDiagnostics();
    final text = utf8.decode(file.bytes);

    expect(file.mimeType, 'text/plain');
    expect(text, contains('FormatException'));
    expect(text, isNot(contains('125')));
    expect(text, isNot(contains('note')));
  });

  group('backup history', () {
    BackupHistory history() =>
        serviceLocator<BackupHistoryStore>().history.value;

    DataManagementController saving(
      String? location, {
      BackupHistoryStore? store,
    }) => DataManagementController(
      backupRestoreService: serviceLocator<BackupRestoreService>(),
      exportService: _FakeExportService(location),
      backupFilePicker: serviceLocator<BackupFilePicker>(),
      transactionRepository: transactions,
      categoryRepository: serviceLocator<CategoryRepository>(),
      buildReport: serviceLocator<BuildReport>(),
      backupHistory: store ?? serviceLocator<BackupHistoryStore>(),
      logger: AppLogger(debugPrintEnabled: false),
    );

    test('counts a backup only when its file was saved', () async {
      final file = await controller.buildBackup();

      await saving(null).saveBackup(file);
      expect(history().lastBackupAt, isNull);

      await saving('/downloads/backup.json').saveBackup(file);
      expect(history().lastBackupAt, isNotNull);
    });

    test('replacing everything from a file counts, merging does not', () async {
      final file = await controller.buildBackup();

      await controller.restore(file.bytes, mode: BackupImportMode.merge);
      expect(history().lastBackupAt, isNull);

      await controller.restore(file.bytes, mode: BackupImportMode.replace);
      expect(history().lastBackupAt, isNotNull);

      await controller.deleteAllLocalData();
      expect(history(), const BackupHistory());
    });

    test('a history that cannot be written does not fail the save', () async {
      final file = await controller.buildBackup();
      expect(
        await saving('/b.json', store: _BrokenHistory()).saveBackup(file),
        '/b.json',
      );
    });
  });
}

class _FakeExportService implements DataExportService {
  _FakeExportService(this.location);

  final String? location;

  @override
  Future<String?> save(ExportedFile file) async => location;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _BrokenHistory extends InMemoryBackupHistoryStore {
  @override
  Future<void> recordBackup(DateTime at) => throw StateError('disk full');
}
