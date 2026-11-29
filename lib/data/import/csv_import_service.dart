import 'package:crypto/crypto.dart';

import '../../domain/entities/category.dart';
import '../../domain/entities/financial_transaction.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/usecases/import/csv_import_plan.dart';
import '../../domain/usecases/import/csv_table.dart';
import 'csv_file_picker.dart';

/// A parsed file plus what is needed to preview it.
class CsvImportSource {
  const CsvImportSource({
    required this.fileName,
    required this.fileKey,
    required this.table,
    required this.suggestedMapping,
    required this.categories,
    required this.existing,
  });

  final String fileName;

  /// Stable per file content; part of every imported transaction's ID.
  final String fileKey;
  final CsvTable table;
  final CsvColumnMapping suggestedMapping;
  final List<Category> categories;
  final List<FinancialTransaction> existing;
}

/// Reads CSV files and writes reviewed rows. Nothing is written until
/// [commit], and then in a single batch.
class CsvImportService {
  const CsvImportService({
    required CsvFilePicker picker,
    required TransactionRepository transactions,
    required CategoryRepository categories,
  }) : _picker = picker,
       _transactions = transactions,
       _categories = categories;

  final CsvFilePicker _picker;
  final TransactionRepository _transactions;
  final CategoryRepository _categories;

  /// Throws [CsvFilePickerException] or [CsvReadException].
  Future<CsvImportSource?> pickAndRead() async {
    final file = await _picker.pickCsvFile();
    if (file == null) {
      return null;
    }
    final table = CsvTable.parse(file.bytes);
    return CsvImportSource(
      fileName: file.name,
      fileKey: sha256.convert(file.bytes).toString().substring(0, 16),
      table: table,
      suggestedMapping: suggestCsvMapping(table),
      categories: await _categories.getCategories(includeHidden: true),
      existing: await _transactions.getTransactions(),
    );
  }

  /// Writes the ready rows; returns how many were written.
  Future<int> commit(CsvImportPreview preview) async {
    final transactions = preview.transactionsToImport;
    if (transactions.isNotEmpty) {
      await _transactions.saveTransactions(transactions);
    }
    return transactions.length;
  }
}
