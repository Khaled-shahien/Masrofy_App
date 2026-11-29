import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/catalog/default_category_catalog.dart';
import 'package:masrofy/domain/entities/category.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/import/csv_import_plan.dart';
import 'package:masrofy/domain/usecases/import/csv_table.dart';
import 'package:masrofy/domain/value_objects/money.dart';

Matcher _readFails(CsvReadFailure failure) => throwsA(
  isA<CsvReadException>().having((e) => e.failure, 'failure', failure),
);

CsvImportPreview _preview(
  String csv, {
  CsvColumnMapping? mapping,
  List<FinancialTransaction> existing = const [],
  List<Category> categories = defaultCategories,
  CategoryNameResolver? localizedName,
  String fileKey = 'file1',
}) {
  final table = CsvTable.parseText(csv);
  return buildCsvImportPreview(
    table: table,
    mapping: mapping ?? suggestCsvMapping(table),
    accountId: 'acc_cash',
    fileKey: fileKey,
    categories: categories,
    existing: existing,
    now: DateTime(2026, 11, 29, 12),
    localizedName: localizedName,
  );
}

FinancialTransaction _saved({
  required String id,
  required DateTime date,
  required int minor,
  TransactionType type = TransactionType.expense,
  String accountId = 'acc_cash',
}) => FinancialTransaction(
  id: id,
  type: type,
  amount: Money.minor(minor),
  categoryId: 'expense_other',
  date: date,
  accountId: accountId,
  createdAt: date,
  updatedAt: date,
);

void main() {
  group('CsvTable', () {
    test('handles quotes, escaped quotes, line breaks and CRLF', () {
      final table = CsvTable.parseText(
        'Date,Note,Amount\r\n'
        '01/11/2026,"Lunch, with ""Ali""",-120.50\r\n'
        '\r\n'
        '02/11/2026,"two\nlines",300\n',
      );
      expect(table.rows, hasLength(3));
      expect(table.rows[1], ['01/11/2026', 'Lunch, with "Ali"', '-120.50']);
      expect(table.rows[2][1], 'two\nlines');
      expect(table.delimiter, ',');
    });

    test('detects semicolons and tabs and strips a BOM', () {
      expect(CsvTable.parseText('﻿a;b;c\n1;2;3').rows.first, [
        'a',
        'b',
        'c',
      ]);
      expect(CsvTable.parseText('a\tb\n1\t2').delimiter, '\t');
    });

    test('rejects binary, empty, unterminated and oversized input', () {
      expect(
        () => CsvTable.parse(Uint8List.fromList([0xFF, 0xFE, 0x00, 0x41])),
        _readFails(CsvReadFailure.notText),
      );
      expect(
        () => CsvTable.parseText('\n\n'),
        _readFails(CsvReadFailure.empty),
      );
      expect(
        () => CsvTable.parseText('a,"b\n1,2'),
        _readFails(CsvReadFailure.unterminatedQuote),
      );
      final big = List.filled(CsvTable.maxRows + 2, '1,2').join('\n');
      expect(
        () => CsvTable.parseText(big),
        _readFails(CsvReadFailure.tooManyRows),
      );
      // A header plus exactly maxRows data rows is fine.
      final ok = List.filled(CsvTable.maxRows + 1, '1,2').join('\n');
      expect(CsvTable.parseText(ok).rows, hasLength(CsvTable.maxRows + 1));
    });

    test('decodes UTF-8 Arabic', () {
      final table = CsvTable.parse(
        Uint8List.fromList(utf8.encode('التاريخ,المبلغ\n١/١١/٢٠٢٦,٥٠')),
      );
      expect(table.rows[1], ['١/١١/٢٠٢٦', '٥٠']);
    });
  });

  group('cell parsing', () {
    test('amounts are exact and tolerate bank formatting', () {
      expect(parseCsvAmount('1,250.50'), const Money.minor(125050));
      expect(parseCsvAmount('EGP 1,250.50'), const Money.minor(125050));
      expect(parseCsvAmount('٥٠٫٢٥ ج.م'), const Money.minor(5025));
      expect(parseCsvAmount('-99.9'), const Money.minor(-9990));
      expect(parseCsvAmount('(100.00)'), const Money.minor(-10000));
      expect(parseCsvAmount('100.00-'), const Money.minor(-10000));
      expect(parseCsvAmount('0.1'), const Money.minor(10));
      expect(parseCsvAmount(''), isNull);
      expect(parseCsvAmount('abc'), isNull);
      expect(parseCsvAmount('1.234'), isNull); // three decimals: not guessed
      expect(parseCsvAmount('1,5'), isNull);
    });

    test('dates honor the chosen order and reject impossible days', () {
      expect(
        parseCsvDate('05/11/2026', CsvDateFormat.dayMonthYear),
        DateTime(2026, 11, 5),
      );
      expect(
        parseCsvDate('05/11/2026', CsvDateFormat.monthDayYear),
        DateTime(2026, 5, 11),
      );
      expect(
        parseCsvDate('2026-11-05 14:32', CsvDateFormat.yearMonthDay),
        DateTime(2026, 11, 5),
      );
      expect(
        parseCsvDate('2026-11-05T14:32:00Z', CsvDateFormat.yearMonthDay),
        DateTime(2026, 11, 5),
      );
      expect(
        parseCsvDate('5.11.26', CsvDateFormat.dayMonthYear),
        DateTime(2026, 11, 5),
      );
      expect(
        parseCsvDate('٥/١١/٢٠٢٦', CsvDateFormat.dayMonthYear),
        DateTime(2026, 11, 5),
      );
      expect(parseCsvDate('31/02/2026', CsvDateFormat.dayMonthYear), isNull);
      expect(parseCsvDate('2026-11-05', CsvDateFormat.dayMonthYear), isNull);
      expect(parseCsvDate('yesterday', CsvDateFormat.dayMonthYear), isNull);
    });
  });

  group('suggestCsvMapping', () {
    test('recognizes a bank export with debit and credit columns', () {
      final table = CsvTable.parseText(
        'Posting Date,Description,Debit,Credit,Balance\n'
        '2026-11-01,ATM,500.00,,1000\n'
        '2026-11-02,Salary,,9000.00,10000\n',
      );
      final mapping = suggestCsvMapping(table);
      expect(mapping.hasHeader, isTrue);
      expect(mapping.dateColumn, 0);
      expect(mapping.dateFormat, CsvDateFormat.yearMonthDay);
      expect(mapping.amountMode, CsvAmountMode.debitCredit);
      expect(mapping.amountColumn, 2);
      expect(mapping.creditColumn, 3);
      expect(mapping.noteColumn, 1);
    });

    test('recognizes Arabic headers', () {
      final table = CsvTable.parseText(
        'التاريخ,البيان,المبلغ,الفئة\n05/11/2026,بنزين,-300,مواصلات\n',
      );
      final mapping = suggestCsvMapping(table);
      expect(mapping.dateColumn, 0);
      expect(mapping.noteColumn, 1);
      expect(mapping.amountColumn, 2);
      expect(mapping.categoryColumn, 3);
      expect(mapping.amountMode, CsvAmountMode.signed);
    });

    test('a file without a header is read from the first row', () {
      final table = CsvTable.parseText('13/11/2026,coffee,45\n');
      final mapping = suggestCsvMapping(table);
      expect(mapping.hasHeader, isFalse);
      expect(mapping.amountColumn, 2);
      expect(mapping.dateFormat, CsvDateFormat.dayMonthYear);
    });
  });

  group('buildCsvImportPreview', () {
    test('signed amounts become income and expenses on the chosen account', () {
      final preview = _preview(
        'Date,Note,Amount\n'
        '01/11/2026,Groceries,-250.75\n'
        '02/11/2026,Freelance,1500\n',
      );
      final [expense, income] = preview.transactionsToImport;
      expect(expense.type, TransactionType.expense);
      expect(expense.amount, const Money.minor(25075));
      expect(expense.categoryId, 'expense_other');
      expect(expense.note, 'Groceries');
      expect(expense.accountId, 'acc_cash');
      expect(expense.date, DateTime(2026, 11));
      expect(expense.id, 'csv_file1_2');
      expect(income.type, TransactionType.income);
      expect(income.categoryId, 'income_other');
    });

    test('invalid rows are reported with a reason and never imported', () {
      final preview = _preview(
        'Date,Out,In\n'
        '31/02/2026,10,\n'
        '01/11/2026,abc,\n'
        '01/11/2026,10,20\n'
        '01/11/2026,,\n'
        '01/11/2026,0.00,5\n',
        mapping: const CsvColumnMapping(
          dateColumn: 0,
          amountColumn: 1,
          creditColumn: 2,
          amountMode: CsvAmountMode.debitCredit,
        ),
      );
      expect(
        [for (final r in preview.rows) r.issue],
        [
          CsvRowIssue.badDate,
          CsvRowIssue.badAmount,
          CsvRowIssue.conflictingAmounts,
          CsvRowIssue.zeroAmount,
          null,
        ],
      );
      expect(preview.rows.last.transaction!.type, TransactionType.income);
      expect(preview.transactionsToImport, hasLength(1));
    });

    test('"all expenses" ignores the sign', () {
      final preview = _preview(
        'Date,Amount\n01/11/2026,120\n02/11/2026,-80\n',
        mapping: const CsvColumnMapping(
          dateColumn: 0,
          amountColumn: 1,
          amountMode: CsvAmountMode.allExpenses,
        ),
      );
      expect(
        preview.transactionsToImport.map((t) => (t.type, t.amount)),
        [
          (TransactionType.expense, const Money.minor(12000)),
          (TransactionType.expense, const Money.minor(8000)),
        ],
      );
    });

    test('categories match stored or localized names of the same type', () {
      final preview = _preview(
        'Date,Amount,Category\n'
        '01/11/2026,-30,مواصلات\n'
        '01/11/2026,-30,Unknown\n'
        '01/11/2026,500,مواصلات\n',
        localizedName: (c) => c.id == 'expense_transport' ? 'مواصلات' : c.name,
      );
      final rows = preview.rows;
      expect(rows[0].transaction!.categoryId, 'expense_transport');
      expect(rows[0].categoryMatched, isTrue);
      expect(rows[1].transaction!.categoryId, 'expense_other');
      expect(rows[1].categoryMatched, isFalse);
      // An income row never lands in an expense category.
      expect(rows[2].transaction!.categoryId, 'income_other');
    });

    test('rows already saved are duplicates, counted one for one', () {
      final day = DateTime(2026, 11);
      final preview = _preview(
        'Date,Amount\n'
        '01/11/2026,-45\n'
        '01/11/2026,-45\n'
        '01/11/2026,-45\n',
        existing: [
          _saved(id: 'a', date: day, minor: 4500),
          _saved(id: 'b', date: day.add(const Duration(hours: 9)), minor: 4500),
          // Different account: not the same money.
          _saved(id: 'c', date: day, minor: 4500, accountId: 'bank'),
        ],
      );
      expect(
        [for (final r in preview.rows) r.status],
        [
          CsvRowStatus.duplicate,
          CsvRowStatus.duplicate,
          CsvRowStatus.ready,
        ],
      );
    });

    test('importing the same file again adds nothing', () {
      const csv = 'Date,Amount\n01/11/2026,-45\n02/11/2026,-60\n';
      final first = _preview(csv).transactionsToImport;
      // The user then edited one imported row's amount.
      final edited = [
        first[0].copyWith(amount: const Money.minor(1)),
        first[1],
      ];
      final again = _preview(csv, existing: edited);
      expect(again.count(CsvRowStatus.duplicate), 2);
      expect(again.transactionsToImport, isEmpty);
    });

    test('long notes are trimmed and whitespace collapsed', () {
      final note = 'x' * 300;
      final preview = _preview(
        'Date,Note,Amount\n01/11/2026,"  a \n b",-1\n'
        '01/11/2026,$note,-1\n',
      );
      expect(preview.rows[0].transaction!.note, 'a b');
      expect(
        preview.rows[1].transaction!.note,
        hasLength(csvMaxNoteLength),
      );
    });
  });
}
