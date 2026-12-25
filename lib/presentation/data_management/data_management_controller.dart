import 'dart:convert';
import 'dart:typed_data';

import '../../core/app_info.dart';
import '../../core/diagnostics/app_logger.dart';
import '../../core/export/export_file_namer.dart';
import '../../core/settings/backup_history_store.dart';
import '../../data/backup/backup_file_picker.dart';
import '../../data/backup/backup_restore_service.dart';
import '../../data/export/data_export_service.dart';
import '../../data/receipts/receipt_store.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/export_labels.dart';
import '../../domain/entities/exported_file.dart';
import '../../domain/entities/financial_transaction.dart';
import '../../domain/entities/report_filter.dart';
import '../../domain/entities/report_summary.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/usecases/reports/build_report.dart';

/// Formats the date range shown in a report PDF header.
typedef ReportRangeLabel = String Function(DateTime start, DateTime end);

/// Orchestrates backup, restore, export and data deletion for the UI.
///
/// Screens own dialogs, progress and messages; everything that touches
/// repositories, services or files goes through this class so it can be
/// tested without widgets and so widgets do not reach into the service
/// locator (AUDIT M-18). Provided to the tree with a `RepositoryProvider`.
class DataManagementController {
  DataManagementController({
    required BackupRestoreService backupRestoreService,
    required DataExportService exportService,
    required BackupFilePicker backupFilePicker,
    required TransactionRepository transactionRepository,
    required CategoryRepository categoryRepository,
    required BuildReport buildReport,
    ReceiptStore? receipts,
    BackupHistoryStore? backupHistory,
    AppLogger? logger,
    ExportFileNamer namer = const ExportFileNamer(),
  }) : _backup = backupRestoreService,
       _export = exportService,
       _picker = backupFilePicker,
       _transactions = transactionRepository,
       _categories = categoryRepository,
       _buildReport = buildReport,
       _receipts = receipts,
       _backupHistory = backupHistory,
       _logger = logger,
       _namer = namer;

  final BackupRestoreService _backup;
  final DataExportService _export;
  final BackupFilePicker _picker;
  final TransactionRepository _transactions;
  final CategoryRepository _categories;
  final BuildReport _buildReport;
  final ReceiptStore? _receipts;
  final BackupHistoryStore? _backupHistory;
  final AppLogger? _logger;
  final ExportFileNamer _namer;

  AppLogger get _log => _logger ?? AppLogger.instance;

  /// Encrypted when [passphrase] is given (recommended).
  Future<ExportedFile> buildBackup({String? passphrase}) =>
      _backup.buildBackupFile(passphrase: passphrase);

  /// Whether a picked file needs a passphrase before it can be restored.
  bool isEncryptedBackup(Uint8List bytes) =>
      BackupRestoreService.isEncrypted(bytes);

  Future<ExportedFile> buildTransactionsExcel({
    required String localeName,
    ExportLabels? labels,
  }) async {
    final transactions = await _transactions.getTransactions();
    final categories = await _categories.getCategories(includeHidden: true);
    return _export.buildTransactionsExcel(
      transactions: transactions,
      categoriesById: {
        for (final category in categories) category.id: category,
      },
      localeName: localeName,
      labels: labels,
    );
  }

  /// Builds the current-month report PDF.
  Future<ExportedFile> buildMonthReportPdf({
    required String title,
    required ReportRangeLabel rangeLabel,
    required String localeName,
    ExportLabels? labels,
  }) async {
    final transactions = await _transactions.getTransactions();
    final categories = await _categories.getCategories(includeHidden: true);
    final report = _buildReport(
      transactions: transactions,
      filter: const ReportFilter(),
    );
    return _export.buildReportPdf(
      report: report,
      categoriesById: {
        for (final category in categories) category.id: category,
      },
      title: title,
      dateRangeLabel: rangeLabel(
        report.range.start,
        report.range.lastDay,
      ),
      localeName: localeName,
      labels: labels,
    );
  }

  /// Excel export of an already-filtered set of transactions.
  ExportedFile buildExcelFrom({
    required Iterable<FinancialTransaction> transactions,
    required Map<String, Category> categoriesById,
    required String localeName,
    ExportLabels? labels,
  }) {
    return _export.buildTransactionsExcel(
      transactions: transactions,
      categoriesById: categoriesById,
      localeName: localeName,
      labels: labels,
    );
  }

  /// PDF export of an already-built report.
  Future<ExportedFile> buildPdfFrom({
    required ReportData report,
    required Map<String, Category> categoriesById,
    required String title,
    required String dateRangeLabel,
    required String localeName,
    ExportLabels? labels,
  }) {
    return _export.buildReportPdf(
      report: report,
      categoriesById: categoriesById,
      title: title,
      dateRangeLabel: dateRangeLabel,
      localeName: localeName,
      labels: labels,
    );
  }

  /// The local diagnostics log as a text file (no financial data).
  ExportedFile buildDiagnostics() {
    final text = _log.exportAsText(appVersion: AppInfo.version);
    return ExportedFile(
      fileName: _namer.diagnosticsText(),
      mimeType: 'text/plain',
      bytes: Uint8List.fromList(utf8.encode(text)),
    );
  }

  /// Lets the user save [file]; returns `null` when they cancel.
  Future<String?> save(ExportedFile file) => _export.save(file);

  /// [save] for a backup file; remembers when it was last done.
  Future<String?> saveBackup(ExportedFile file) async {
    final location = await save(file);
    if (location != null) {
      await _noteBackup((history) => history.recordBackup(DateTime.now()));
    }
    return location;
  }

  /// The history only feeds a reminder, so failing to write it must not turn
  /// a finished save, restore or deletion into an error.
  Future<void> _noteBackup(
    Future<void> Function(BackupHistoryStore history) write,
  ) async {
    final history = _backupHistory;
    if (history == null) {
      return;
    }
    try {
      await write(history);
    } on Object catch (error, stackTrace) {
      _log.error('backup', error, stackTrace: stackTrace);
    }
  }

  Future<void> sharePdf(ExportedFile file) => _export.sharePdf(file);

  /// Throws [BackupFilePickerException] for invalid files.
  Future<PickedBackupFile?> pickBackup() => _picker.pickBackupFile();

  Future<BackupRestoreResult> restore(
    Uint8List bytes, {
    required BackupImportMode mode,
    String? passphrase,
  }) async {
    final result = await _backup.restoreBackupBytes(
      bytes,
      mode: mode,
      passphrase: passphrase,
    );
    if (mode == BackupImportMode.replace) {
      // The phone now holds exactly what the file holds.
      await _noteBackup((history) => history.recordBackup(DateTime.now()));
    }
    _log.info('backup', 'restore completed (${mode.name})');
    return result;
  }

  Future<void> deleteAllLocalData() async {
    await _backup.deleteAllLocalData();
    // Photos are not in the data stores; delete them (and their key) too.
    await _receipts?.deleteAll();
    await _noteBackup((history) => history.clear());
    _log.info('backup', 'local data deleted by user');
  }
}
