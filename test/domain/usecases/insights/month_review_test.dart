import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/insights/month_review.dart';
import 'package:masrofy/domain/value_objects/money.dart';

var _next = 0;

FinancialTransaction _entry(
  num amount,
  DateTime date, {
  String category = 'food',
  TransactionType type = TransactionType.expense,
  bool isRefund = false,
}) => FinancialTransaction(
  id: 't${_next++}',
  type: type,
  amount: Money.fromMajor(amount),
  categoryId: category,
  date: date,
  isRefund: isRefund,
  createdAt: date,
  updatedAt: date,
);

void main() {
  DateTime nov(int day, [int hour = 12]) => DateTime(2026, 11, day, hour);
  DateTime oct(int day) => DateTime(2026, 10, day);

  MonthReview? review(List<FinancialTransaction> transactions) =>
      buildMonthReview(transactions: transactions, month: nov(17));

  final november = [
    _entry(8000, nov(1), type: TransactionType.income, category: 'salary'),
    _entry(300, nov(3)),
    _entry(150, nov(3, 23)),
    _entry(1200, nov(9), category: 'clothes'),
    _entry(200, nov(20), category: 'transport'),
    _entry(90, nov(30, 23), category: 'cafe'),
  ];

  test('adds the month up and leaves other months out', () {
    final result = review([
      ...november,
      _entry(999, DateTime(2026, 12)),
      _entry(999, DateTime(2026, 9, 30)),
    ])!;
    expect(result.month, DateTime(2026, 11));
    expect(result.spent, Money.fromMajor(1940));
    expect(result.income, Money.fromMajor(8000));
    expect(result.left, Money.fromMajor(6060));
    expect(result.spentBefore, isNull);
    expect(result.entryCount, 6);
    expect(result.topCategories.map((c) => c.categoryId), [
      'clothes',
      'food',
      'transport',
    ]);
  });

  test('finds the biggest purchase, the biggest day and quiet days', () {
    final result = review(november)!;
    expect(result.biggestExpense!.amount, Money.fromMajor(1200));
    expect(result.biggestDay, DateTime(2026, 11, 9));
    expect(result.biggestDaySpent, Money.fromMajor(1200));
    // Spending on 4 of 30 days.
    expect(result.noSpendDays, 26);
  });

  test('a refund lowers spending and is never the biggest purchase', () {
    final result = review([
      ...november,
      _entry(1200, nov(12), category: 'clothes', isRefund: true),
    ])!;
    expect(result.spent, Money.fromMajor(740));
    expect(
      result.topCategories.map((c) => c.categoryId),
      isNot(contains('clothes')),
    );
    expect(result.biggestExpense!.isRefund, isFalse);
  });

  test('compares categories with the month before', () {
    final result = review([
      ...november,
      _entry(200, oct(4)),
      _entry(900, oct(6), category: 'transport'),
      // Too small a base for a percentage to mean anything.
      _entry(20, oct(7), category: 'cafe'),
    ])!;
    expect(result.spentBefore, Money.fromMajor(1120));
    expect(result.mostRisen!.categoryId, 'food');
    expect(result.mostRisen!.change, Money.fromMajor(250));
    expect(result.mostFallen!.categoryId, 'transport');
    expect(result.mostFallen!.change, Money.fromMajor(-700));
  });

  test('says nothing about a month with hardly any entries', () {
    expect(review(november.take(4).toList()), isNull);
  });

  test('January looks back at December of the year before', () {
    final result = buildMonthReview(
      transactions: [
        for (var day = 1; day <= 5; day++) _entry(10, DateTime(2027, 1, day)),
        _entry(70, DateTime(2026, 12, 31)),
      ],
      month: DateTime(2027),
    )!;
    expect(result.spentBefore, Money.fromMajor(70));
    expect(result.noSpendDays, 26);
  });
}
