import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../../core/export/export_file_namer.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/export_labels.dart';
import '../../domain/entities/exported_file.dart';
import '../../domain/entities/financial_transaction.dart';

class TransactionExcelExporter {
  const TransactionExcelExporter({ExportFileNamer? namer})
    : _namer = namer ?? const ExportFileNamer();

  final ExportFileNamer _namer;

  ExportedFile build({
    required Iterable<FinancialTransaction> transactions,
    required Map<String, Category> categoriesById,
    required String localeName,
    ExportLabels? labels,
  }) {
    final text = labels ?? ExportLabels.english();
    final workbook = Excel.createExcel();
    final sheet = workbook['Transactions'];
    workbook.setDefaultSheet('Transactions');
    sheet.appendRow([
      TextCellValue(text.date),
      TextCellValue(text.type),
      TextCellValue(text.category),
      TextCellValue(text.amount),
      TextCellValue(text.account),
      TextCellValue(text.person),
      TextCellValue(text.note),
    ]);

    for (final transaction in transactions) {
      sheet.appendRow([
        TextCellValue(_dateText(transaction.date)),
        TextCellValue(
          transaction.isRefund ? text.refund : text.typeName(transaction.type),
        ),
        TextCellValue(
          text.categoryName(
            categoriesById[transaction.categoryId],
            transaction.categoryId,
          ),
        ),
        DoubleCellValue(transaction.amount.major),
        TextCellValue(
          transaction.accountId == null
              ? ''
              : text.accountName(transaction.accountId!),
        ),
        TextCellValue(transaction.personName ?? ''),
        TextCellValue(transaction.note ?? ''),
      ]);
    }

    final bytes = workbook.encode();
    if (bytes == null) {
      throw StateError('Failed to encode Excel export.');
    }

    return ExportedFile(
      fileName: _namer.transactionsExcel(),
      mimeType:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      bytes: Uint8List.fromList(bytes),
    );
  }
}

String _dateText(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${date.year}-${two(date.month)}-${two(date.day)}';
}
