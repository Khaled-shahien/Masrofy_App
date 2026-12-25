import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/backup/unsaved_entries.dart';
import 'package:masrofy/domain/value_objects/money.dart';

final _now = DateTime(2026, 12, 25, 12);

List<FinancialTransaction> _entries(int count, DateTime at) => [
  for (var i = 0; i < count; i++)
    FinancialTransaction(
      id: '$at-$i',
      type: TransactionType.expense,
      amount: Money.fromMajor(10),
      categoryId: 'food',
      date: at,
      createdAt: at,
      updatedAt: at,
    ),
];

int? _due(
  List<FinancialTransaction> transactions, {
  DateTime? last,
  DateTime? snoozed,
}) => unsavedEntriesToBackUp(
  transactions,
  lastBackupAt: last,
  snoozedUntil: snoozed,
  now: _now,
);

void main() {
  final weekAgo = _now.subtract(const Duration(days: 7));
  final monthAgo = _now.subtract(const Duration(days: 30));

  test('suggests a first backup after a week of entries', () {
    expect(_due(_entries(12, weekAgo)), 12);
    expect(_due(_entries(12, weekAgo.add(const Duration(hours: 1)))), isNull);
  });

  test('says nothing about a handful of entries', () {
    expect(_due(_entries(unsavedEntriesMinimum - 1, monthAgo)), isNull);
    expect(_due(const []), isNull);
  });

  test('counts only what changed since the last backup', () {
    final entries = [
      ..._entries(40, monthAgo.subtract(const Duration(days: 1))),
      ..._entries(11, weekAgo),
    ];
    expect(_due(entries, last: monthAgo), 11);
    // Everything is in the file already.
    expect(_due(_entries(40, monthAgo), last: monthAgo), isNull);
  });

  test('waits a month after a backup', () {
    expect(
      _due(
        _entries(20, weekAgo),
        last: monthAgo.add(const Duration(hours: 1)),
      ),
      isNull,
    );
  });

  test('stays quiet until the snooze ends', () {
    final entries = _entries(20, monthAgo);
    expect(
      _due(entries, snoozed: _now.add(const Duration(minutes: 1))),
      isNull,
    );
    expect(_due(entries, snoozed: _now), 20);
  });
}
