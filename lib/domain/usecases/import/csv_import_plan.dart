import 'package:equatable/equatable.dart';

import '../../../core/text/numeral_normalizer.dart';
import '../../entities/category.dart';
import '../../entities/financial_transaction.dart';
import '../../entities/transaction_type.dart';
import '../../value_objects/money.dart';
import 'csv_table.dart';

/// Order of day, month and year in a date cell. Separators `-`, `/` and
/// `.` are all accepted; a time after the date is ignored.
enum CsvDateFormat { dayMonthYear, yearMonthDay, monthDayYear }

/// How the amount and its direction are read.
enum CsvAmountMode {
  /// One column; negative is an expense, positive is income.
  signed,

  /// Separate "money out" and "money in" columns (common in bank exports).
  debitCredit,

  /// One column; every row is an expense whatever its sign.
  allExpenses,

  /// One column; every row is income whatever its sign.
  allIncome,
}

/// Which columns hold what. Column indexes are zero-based.
class CsvColumnMapping extends Equatable {
  const CsvColumnMapping({
    required this.dateColumn,
    required this.amountColumn,
    this.hasHeader = true,
    this.dateFormat = CsvDateFormat.dayMonthYear,
    this.amountMode = CsvAmountMode.signed,
    this.creditColumn,
    this.noteColumn,
    this.categoryColumn,
  });

  final bool hasHeader;
  final int dateColumn;
  final CsvDateFormat dateFormat;
  final CsvAmountMode amountMode;

  /// The amount column, or the "money out" column in [CsvAmountMode.debitCredit].
  final int amountColumn;

  /// The "money in" column; used only in [CsvAmountMode.debitCredit].
  final int? creditColumn;
  final int? noteColumn;
  final int? categoryColumn;

  CsvColumnMapping copyWith({
    bool? hasHeader,
    int? dateColumn,
    CsvDateFormat? dateFormat,
    CsvAmountMode? amountMode,
    int? amountColumn,
    int? Function()? creditColumn,
    int? Function()? noteColumn,
    int? Function()? categoryColumn,
  }) {
    return CsvColumnMapping(
      hasHeader: hasHeader ?? this.hasHeader,
      dateColumn: dateColumn ?? this.dateColumn,
      dateFormat: dateFormat ?? this.dateFormat,
      amountMode: amountMode ?? this.amountMode,
      amountColumn: amountColumn ?? this.amountColumn,
      creditColumn: creditColumn != null ? creditColumn() : this.creditColumn,
      noteColumn: noteColumn != null ? noteColumn() : this.noteColumn,
      categoryColumn: categoryColumn != null
          ? categoryColumn()
          : this.categoryColumn,
    );
  }

  @override
  List<Object?> get props => [
    hasHeader,
    dateColumn,
    dateFormat,
    amountMode,
    amountColumn,
    creditColumn,
    noteColumn,
    categoryColumn,
  ];
}

enum CsvRowStatus { ready, duplicate, invalid }

enum CsvRowIssue {
  badDate,
  badAmount,
  zeroAmount,

  /// Both "money out" and "money in" hold an amount.
  conflictingAmounts,

  /// No category exists for the row's type.
  noCategory,
}

class CsvImportRow extends Equatable {
  const CsvImportRow({
    required this.lineNumber,
    required this.status,
    this.issue,
    this.transaction,
    this.categoryMatched = false,
  });

  /// 1-based line in the file, as a spreadsheet would show it.
  final int lineNumber;
  final CsvRowStatus status;
  final CsvRowIssue? issue;

  /// Present unless the row is invalid.
  final FinancialTransaction? transaction;

  /// Whether the category came from the file rather than the fallback.
  final bool categoryMatched;

  @override
  List<Object?> get props => [
    lineNumber,
    status,
    issue,
    transaction,
    categoryMatched,
  ];
}

class CsvImportPreview extends Equatable {
  const CsvImportPreview(this.rows);

  final List<CsvImportRow> rows;

  int count(CsvRowStatus status) =>
      rows.where((row) => row.status == status).length;

  /// What "Import" writes: ready rows only. Duplicates are never written.
  List<FinancialTransaction> get transactionsToImport => [
    for (final row in rows)
      if (row.status == CsvRowStatus.ready) row.transaction!,
  ];

  @override
  List<Object?> get props => [rows];
}

/// Header words used to pre-select columns (English and Arabic).
const _dateHints = ['date', 'تاريخ', 'التاريخ'];
const _amountHints = ['amount', 'مبلغ', 'المبلغ', 'قيمة', 'القيمة'];
const _debitHints = ['debit', 'withdrawal', 'out', 'مدين', 'سحب', 'خصم'];
const _creditHints = ['credit', 'deposit', 'in', 'دائن', 'إيداع', 'ايداع'];
const _noteHints = [
  'note',
  'description',
  'details',
  'narrative',
  'memo',
  'ملاحظة',
  'ملاحظات',
  'البيان',
  'بيان',
  'الوصف',
];
const _categoryHints = ['category', 'فئة', 'الفئة', 'تصنيف', 'التصنيف'];

/// Longest note kept from a cell.
const csvMaxNoteLength = 200;

/// Proposes a mapping from header names and sample values. The user can
/// change everything before importing.
CsvColumnMapping suggestCsvMapping(CsvTable table) {
  final header = table.rows.first;
  int? find(List<String> hints, {Set<int> skip = const {}}) {
    for (var i = 0; i < header.length; i++) {
      if (skip.contains(i)) {
        continue;
      }
      final name = header[i].trim().toLowerCase();
      // Short words ("in", "out") must match exactly: "opening" is not "in".
      if (hints.any(
        (hint) => name == hint || (hint.length > 3 && name.contains(hint)),
      )) {
        return i;
      }
    }
    return null;
  }

  final date = find(_dateHints);
  final hasHeader = date != null || find(_amountHints) != null;
  final dateColumn = date ?? 0;
  final debit = hasHeader ? find(_debitHints, skip: {dateColumn}) : null;
  final credit = hasHeader
      ? find(_creditHints, skip: {dateColumn, ?debit})
      : null;
  final useDebitCredit = debit != null && credit != null;
  final int amount = useDebitCredit
      ? debit
      : (hasHeader ? find(_amountHints, skip: {dateColumn}) : null) ??
            _firstAmountColumn(table, hasHeader: hasHeader, skip: dateColumn) ??
            (dateColumn == 0 ? 1 : 0);
  final used = {dateColumn, amount, ?credit};
  final mapping = CsvColumnMapping(
    hasHeader: hasHeader,
    dateColumn: dateColumn,
    amountMode: useDebitCredit
        ? CsvAmountMode.debitCredit
        : CsvAmountMode.signed,
    amountColumn: amount,
    creditColumn: useDebitCredit ? credit : null,
    noteColumn: hasHeader ? find(_noteHints, skip: used) : null,
    categoryColumn: hasHeader ? find(_categoryHints, skip: used) : null,
  );
  return mapping.copyWith(dateFormat: detectCsvDateFormat(table, mapping));
}

int? _firstAmountColumn(
  CsvTable table, {
  required bool hasHeader,
  required int skip,
}) {
  final sample = table.rows.skip(hasHeader ? 1 : 0).take(20).toList();
  if (sample.isEmpty) {
    return null;
  }
  for (var column = 0; column < table.columnCount; column++) {
    if (column == skip) {
      continue;
    }
    final parsed = sample
        .where((row) => column < row.length)
        .where((row) => parseCsvAmount(row[column]) != null)
        .length;
    if (parsed * 2 > sample.length) {
      return column;
    }
  }
  return null;
}

/// The format that reads the most sample dates; day-first wins ties
/// because it is the Egyptian convention.
CsvDateFormat detectCsvDateFormat(CsvTable table, CsvColumnMapping mapping) {
  final cells = [
    for (final row in table.rows.skip(mapping.hasHeader ? 1 : 0).take(200))
      if (mapping.dateColumn < row.length) row[mapping.dateColumn],
  ];
  var best = CsvDateFormat.dayMonthYear;
  var bestCount = -1;
  for (final format in CsvDateFormat.values) {
    final count = cells.where((c) => parseCsvDate(c, format) != null).length;
    if (count > bestCount) {
      best = format;
      bestCount = count;
    }
  }
  return best;
}

/// Reads a date cell as a local calendar day, or `null` when invalid.
DateTime? parseCsvDate(String cell, CsvDateFormat format) {
  final text = normalizeDigits(cell.trim()).split(RegExp(r'[ T]')).first;
  final parts = text.split(RegExp(r'[-/.]'));
  if (parts.length != 3 || parts.any((p) => !RegExp(r'^\d+$').hasMatch(p))) {
    return null;
  }
  final numbers = parts.map(int.parse).toList();
  final (year, month, day) = switch (format) {
    CsvDateFormat.yearMonthDay => (numbers[0], numbers[1], numbers[2]),
    CsvDateFormat.dayMonthYear => (numbers[2], numbers[1], numbers[0]),
    CsvDateFormat.monthDayYear => (numbers[2], numbers[0], numbers[1]),
  };
  final yearDigits = switch (format) {
    CsvDateFormat.yearMonthDay => parts[0].length,
    _ => parts[2].length,
  };
  final fullYear = switch (yearDigits) {
    2 => 2000 + year,
    4 => year,
    _ => null,
  };
  if (fullYear == null || fullYear < 1970 || fullYear > 2100) {
    return null;
  }
  final date = DateTime(fullYear, month, day);
  if (date.year != fullYear || date.month != month || date.day != day) {
    return null; // e.g. 31/02 rolled over
  }
  return date;
}

/// Reads an amount cell exactly (no floating point). Accepts currency
/// words and symbols (`EGP`, `ج.م`, `LE`), thousands separators, Arabic
/// digits, `(100.00)` and `100.00-` negatives. Returns `null` when the
/// cell is empty or not an amount.
Money? parseCsvAmount(String cell) {
  var text = normalizeDigits(cell.trim())
      .replaceAll(arabicDecimalSeparator, '.')
      .replaceAll(arabicThousandsSeparator, ',')
      .replaceAll(RegExp(r'[^\d.,\-−+()\s]'), '')
      .replaceAll(RegExp(r'^[.\s]+|[.\s]+$'), '')
      .trim();
  if (text.isEmpty) {
    return null;
  }
  var negative = false;
  if (text.startsWith('(') && text.endsWith(')')) {
    negative = true;
    text = text.substring(1, text.length - 1).trim();
  } else if (text.endsWith('-') || text.endsWith('−')) {
    negative = true;
    text = text.substring(0, text.length - 1).trim();
  }
  if (text.contains('(') || text.contains(')')) {
    return null;
  }
  final parsed = Money.tryParse(text, allowNegative: true);
  if (parsed == null) {
    return null;
  }
  return negative ? -parsed.abs() : parsed;
}

/// Resolves the display name of a category for matching file values.
typedef CategoryNameResolver = String Function(Category category);

/// Turns a parsed file into transactions to review. Pure and deterministic:
/// nothing is written here.
///
/// * Every ready row goes to [accountId].
/// * IDs are `csv_<fileKey>_<line>`, so importing the same file again
///   never creates a second copy.
/// * A row is a duplicate when an existing transaction has its ID, or when
///   an existing transaction has the same type, day, amount and account
///   (counted, so two identical coffees in the file match at most the
///   identical entries already saved).
CsvImportPreview buildCsvImportPreview({
  required CsvTable table,
  required CsvColumnMapping mapping,
  required String accountId,
  required String fileKey,
  required List<Category> categories,
  required List<FinancialTransaction> existing,
  required DateTime now,
  CategoryNameResolver? localizedName,
}) {
  final existingIds = {for (final t in existing) t.id};
  final available = <String, int>{};
  for (final transaction in existing) {
    final key = _duplicateKey(transaction);
    available[key] = (available[key] ?? 0) + 1;
  }

  final fallback = {
    for (final type in TransactionType.values)
      type: _fallbackCategory(categories, type),
  };

  final rows = <CsvImportRow>[];
  final start = mapping.hasHeader ? 1 : 0;
  for (var index = start; index < table.rows.length; index++) {
    final cells = table.rows[index];
    final line = index + 1;
    String cell(int? column) =>
        column != null && column < cells.length ? cells[column] : '';

    CsvImportRow invalid(CsvRowIssue issue) => CsvImportRow(
      lineNumber: line,
      status: CsvRowStatus.invalid,
      issue: issue,
    );

    final date = parseCsvDate(cell(mapping.dateColumn), mapping.dateFormat);
    if (date == null) {
      rows.add(invalid(CsvRowIssue.badDate));
      continue;
    }

    final TransactionType type;
    final Money amount;
    switch (mapping.amountMode) {
      case CsvAmountMode.debitCredit:
        final out = _nonZero(parseCsvAmount(cell(mapping.amountColumn)));
        final into = _nonZero(parseCsvAmount(cell(mapping.creditColumn)));
        final outText = cell(mapping.amountColumn).trim();
        final inText = cell(mapping.creditColumn).trim();
        if ((outText.isNotEmpty && out == null && !_isZeroText(outText)) ||
            (inText.isNotEmpty && into == null && !_isZeroText(inText))) {
          rows.add(invalid(CsvRowIssue.badAmount));
          continue;
        }
        if (out != null && into != null) {
          rows.add(invalid(CsvRowIssue.conflictingAmounts));
          continue;
        }
        if (out == null && into == null) {
          rows.add(invalid(CsvRowIssue.zeroAmount));
          continue;
        }
        type = out != null ? TransactionType.expense : TransactionType.income;
        amount = (out ?? into)!.abs();
      case CsvAmountMode.signed ||
          CsvAmountMode.allExpenses ||
          CsvAmountMode.allIncome:
        final value = parseCsvAmount(cell(mapping.amountColumn));
        if (value == null) {
          rows.add(invalid(CsvRowIssue.badAmount));
          continue;
        }
        if (value.isZero) {
          rows.add(invalid(CsvRowIssue.zeroAmount));
          continue;
        }
        type = switch (mapping.amountMode) {
          CsvAmountMode.allExpenses => TransactionType.expense,
          CsvAmountMode.allIncome => TransactionType.income,
          _ =>
            value.isNegative ? TransactionType.expense : TransactionType.income,
        };
        amount = value.abs();
    }
    if (amount > Money.maxInput) {
      rows.add(invalid(CsvRowIssue.badAmount));
      continue;
    }

    final matched = _matchCategory(
      cell(mapping.categoryColumn),
      type,
      categories,
      localizedName,
    );
    final category = matched ?? fallback[type];
    if (category == null) {
      rows.add(invalid(CsvRowIssue.noCategory));
      continue;
    }

    final note = cell(
      mapping.noteColumn,
    ).trim().replaceAll(RegExp(r'\s+'), ' ');
    final stamp = now.add(Duration(microseconds: line));
    final transaction = FinancialTransaction(
      id: 'csv_${fileKey}_$line',
      type: type,
      amount: amount,
      categoryId: category.id,
      date: date,
      note: note.isEmpty
          ? null
          : note.length > csvMaxNoteLength
          ? note.substring(0, csvMaxNoteLength)
          : note,
      accountId: accountId,
      createdAt: stamp,
      updatedAt: stamp,
    );

    var duplicate = existingIds.contains(transaction.id);
    if (!duplicate) {
      final key = _duplicateKey(transaction);
      final left = available[key] ?? 0;
      if (left > 0) {
        available[key] = left - 1;
        duplicate = true;
      }
    }
    rows.add(
      CsvImportRow(
        lineNumber: line,
        status: duplicate ? CsvRowStatus.duplicate : CsvRowStatus.ready,
        transaction: transaction,
        categoryMatched: matched != null,
      ),
    );
  }
  return CsvImportPreview(List.unmodifiable(rows));
}

Money? _nonZero(Money? value) => value == null || value.isZero ? null : value;

bool _isZeroText(String text) => parseCsvAmount(text)?.isZero ?? false;

String _duplicateKey(FinancialTransaction t) =>
    '${t.type.name}|${t.date.year}-${t.date.month}-${t.date.day}|'
    '${t.amount.minorUnits}|${t.accountId}|${t.isRefund}';

Category? _fallbackCategory(List<Category> categories, TransactionType type) {
  final otherId = type == TransactionType.expense
      ? 'expense_other'
      : 'income_other';
  final ofType = categories.where((c) => c.type == type).toList();
  for (final category in ofType) {
    if (category.id == otherId) {
      return category;
    }
  }
  final visible = ofType.where((c) => !c.isHidden);
  return visible.isNotEmpty
      ? visible.first
      : (ofType.isNotEmpty ? ofType.first : null);
}

Category? _matchCategory(
  String value,
  TransactionType type,
  List<Category> categories,
  CategoryNameResolver? localizedName,
) {
  final wanted = value.trim().toLowerCase();
  if (wanted.isEmpty) {
    return null;
  }
  for (final category in categories) {
    if (category.type != type) {
      continue;
    }
    if (category.name.trim().toLowerCase() == wanted ||
        (localizedName?.call(category).trim().toLowerCase() == wanted)) {
      return category;
    }
  }
  return null;
}
