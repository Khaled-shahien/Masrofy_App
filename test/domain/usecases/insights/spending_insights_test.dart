import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/insights/spending_insights.dart';
import 'package:masrofy/domain/value_objects/money.dart';

var _ids = 0;

FinancialTransaction _spend(
  String category,
  DateTime date,
  int pounds, {
  bool refund = false,
  TransactionType type = TransactionType.expense,
}) => FinancialTransaction(
  id: 't${_ids++}',
  type: type,
  amount: Money.minor(pounds * 100),
  categoryId: category,
  date: date,
  isRefund: refund,
  createdAt: date,
  updatedAt: date,
);

void main() {
  // Wednesday 18 November 2026.
  final now = DateTime(2026, 11, 18, 20);

  List<SpendingInsight> insights(List<FinancialTransaction> data) =>
      buildSpendingInsights(
        transactions: data,
        now: now,
        firstWeekday: DateTime.saturday,
      );

  test('compares the same days of last month, not the whole month', () {
    final result = insights([
      _spend('food', DateTime(2026, 10, 5), 1000), // inside 1–18 Oct
      _spend('food', DateTime(2026, 10, 25), 5000), // after 18 Oct: ignored
      _spend('food', DateTime(2026, 11, 5), 1500),
    ]);
    final up = result.firstWhere((i) => i.kind == InsightKind.categoryUp);
    expect(up.categoryId, 'food');
    expect(up.percent, 50);
    expect(up.amount, const Money.minor(150000));
    // Total pace is the same move here.
    expect(
      result.singleWhere((i) => i.kind == InsightKind.paceUp).percent,
      50,
    );
  });

  test('small amounts and small changes stay quiet', () {
    final result = insights([
      _spend('snacks', DateTime(2026, 10, 2), 50), // baseline under 100
      _spend('snacks', DateTime(2026, 11, 2), 500),
      _spend('food', DateTime(2026, 10, 3), 1000),
      _spend('food', DateTime(2026, 11, 3), 1200), // +20 %: under 30 %
    ]);
    expect(
      result.where(
        (i) =>
            i.kind == InsightKind.categoryUp ||
            i.kind == InsightKind.categoryDown,
      ),
      isEmpty,
    );
  });

  test('refunds lower spending and income is ignored', () {
    final result = insights([
      _spend('clothes', DateTime(2026, 10, 4), 1000),
      _spend('clothes', DateTime(2026, 11, 4), 1000),
      _spend('clothes', DateTime(2026, 11, 9), 600, refund: true),
      _spend(
        'salary',
        DateTime(2026, 11),
        20000,
        type: TransactionType.income,
      ),
    ]);
    final down = result.singleWhere((i) => i.kind == InsightKind.categoryDown);
    expect(down.categoryId, 'clothes');
    expect(down.percent, 60);
    expect(down.amount, const Money.minor(40000));
  });

  test('top category this week needs a little activity', () {
    expect(
      insights([
        _spend('fun', DateTime(2026, 11, 16), 300),
      ]).where((i) => i.kind == InsightKind.topCategoryWeek),
      isEmpty,
    );
    final result = insights([
      _spend('fun', DateTime(2026, 11, 16), 300),
      _spend('food', DateTime(2026, 11, 17), 200),
      _spend('fun', DateTime(2026, 11, 13), 900), // previous week
    ]);
    final top = result.singleWhere(
      (i) => i.kind == InsightKind.topCategoryWeek,
    );
    expect(top.categoryId, 'fun');
    expect(top.amount, const Money.minor(30000));
  });

  test('no-spend days count only since the user started recording', () {
    // Started on the 10th: 10–17 has spending on 10 and 12 only → 6 days.
    final result = insights([
      _spend('food', DateTime(2026, 11, 10), 50),
      _spend('food', DateTime(2026, 11, 12), 50),
    ]);
    expect(
      result.singleWhere((i) => i.kind == InsightKind.noSpendDays).count,
      6,
    );
    expect(insights(const []), isEmpty);
  });

  test('early in the month there are no month comparisons', () {
    final result = buildSpendingInsights(
      transactions: [
        _spend('food', DateTime(2026, 10), 1000),
        _spend('food', DateTime(2026, 11), 3000),
      ],
      now: DateTime(2026, 11, 2),
    );
    expect(
      result.where(
        (i) => i.kind == InsightKind.categoryUp || i.kind == InsightKind.paceUp,
      ),
      isEmpty,
    );
  });

  test('at most three, most useful first; 31st compares with 30 Nov', () {
    final data = [
      _spend('food', DateTime(2026, 11, 3), 1000),
      _spend('food', DateTime(2026, 12, 2), 3000),
      _spend('fun', DateTime(2026, 11, 4), 1000),
      _spend('fun', DateTime(2026, 12, 30), 100),
      _spend('fun', DateTime(2026, 12, 31), 100),
    ];
    final result = buildSpendingInsights(
      transactions: data,
      now: DateTime(2026, 12, 31),
      firstWeekday: DateTime.saturday,
    );
    expect(result.length, lessThanOrEqualTo(InsightRules.maxShown));
    expect(result.first.kind, InsightKind.categoryUp);
    expect(result.first.categoryId, 'food');
  });
}
