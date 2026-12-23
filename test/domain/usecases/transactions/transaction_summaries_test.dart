import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/transactions/frequent_categories.dart';
import 'package:masrofy/domain/usecases/transactions/net_totals.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/presentation/models/date_presets.dart';

void main() {
  final now = DateTime(2026, 12, 20, 15);
  var ids = 0;
  FinancialTransaction tx(
    String category,
    DateTime date, {
    TransactionType type = TransactionType.expense,
    int pounds = 10,
    bool isRefund = false,
  }) => FinancialTransaction(
    id: 'tx-${ids++}',
    type: type,
    amount: Money.fromMajor(pounds),
    categoryId: category,
    date: date,
    createdAt: date,
    updatedAt: date,
    isRefund: isRefund,
  );

  test('frequent categories: most used, then most recent', () {
    final transactions = [
      tx('food', DateTime(2026, 12, 3)),
      tx('food', DateTime(2026, 12, 2)),
      tx('transport', DateTime(2026, 12, 10)),
      tx('bills', DateTime(2026, 12, 15)),
      // Ignored: other type, refund, too old, not happened yet.
      tx('salary', DateTime(2026, 12, 3), type: TransactionType.income),
      tx('clothes', DateTime(2026, 12, 3), isRefund: true),
      tx('travel', DateTime(2026, 1, 5)),
      tx('gifts', DateTime(2026, 12, 25)),
    ];
    expect(
      frequentCategoryIds(
        transactions,
        type: TransactionType.expense,
        now: now,
      ),
      ['food', 'bills', 'transport'],
    );
    expect(
      frequentCategoryIds(
        transactions,
        type: TransactionType.expense,
        now: now,
        limit: 1,
      ),
      ['food'],
    );
  });

  test('net totals: refunds lower spending and are not income', () {
    final totals = netTotals([
      tx('food', now, pounds: 100),
      tx('food', now, pounds: 30, isRefund: true),
      tx('salary', now, type: TransactionType.income, pounds: 500),
    ]);
    expect(totals.expense, Money.fromMajor(70));
    expect(totals.income, Money.fromMajor(500));
  });

  test('date presets cross year and month ends', () {
    final presets = datePresets(
      DateTime(2027, 1, 1, 9),
      firstWeekday: DateTime.saturday,
    );
    expect(presets.thisWeek, (
      start: DateTime(2026, 12, 26),
      end: DateTime(2027),
    ));
    expect(presets.thisMonth, (
      start: DateTime(2027),
      end: DateTime(2027, 1, 31),
    ));
    expect(presets.lastMonth, (
      start: DateTime(2026, 12),
      end: DateTime(2026, 12, 31),
    ));
  });
}
