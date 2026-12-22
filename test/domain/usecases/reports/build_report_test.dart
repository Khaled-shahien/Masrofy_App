import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/report_filter.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/reports/build_report.dart';
import 'package:masrofy/domain/value_objects/money.dart';

void main() {
  test('resolves week and leap-year month boundaries', () {
    final week = const ReportFilter(
      periodType: ReportPeriodType.thisWeek,
    ).resolveDateRange(DateTime(2026, 7, 12));
    expect(week.start, DateTime(2026, 7, 6));
    expect(week.endExclusive, DateTime(2026, 7, 13));

    final leapFebruary = const ReportFilter().resolveDateRange(
      DateTime(2024, 2, 14),
    );
    expect(leapFebruary.dayCount, 29);
  });

  test('aggregates totals, category ratios, trend, and comparison safely', () {
    final report = BuildReport(now: () => DateTime(2026, 7, 15))(
      filter: const ReportFilter(),
      transactions: [
        _transaction(
          id: 'expense-1',
          amount: Money.fromMajor(300),
          type: TransactionType.expense,
          categoryId: 'food',
          date: DateTime(2026, 7, 10),
        ),
        _transaction(
          id: 'expense-2',
          amount: Money.fromMajor(100),
          type: TransactionType.expense,
          categoryId: 'transport',
          date: DateTime(2026, 7, 11),
        ),
        _transaction(
          id: 'income-1',
          amount: Money.fromMajor(800),
          type: TransactionType.income,
          categoryId: 'salary',
          date: DateTime(2026, 7, 11),
        ),
        _transaction(
          id: 'previous',
          amount: Money.fromMajor(250),
          type: TransactionType.expense,
          categoryId: 'food',
          date: DateTime(2026, 6, 10),
        ),
      ],
    );

    expect(report.summary.totalExpense, Money.fromMajor(400));
    expect(report.summary.totalIncome, Money.fromMajor(800));
    expect(report.summary.netBalance, Money.fromMajor(400));
    expect(report.summary.highestExpenseTransaction?.id, 'expense-1');
    expect(report.summary.highestSpendingCategory?.categoryId, 'food');
    expect(report.categorySummaries.first.expenseRatio, 0.75);
    expect(report.summary.comparison.previousExpense, Money.fromMajor(250));
    expect(report.summary.comparison.changeAmount, Money.fromMajor(150));
    expect(report.timeSeries, hasLength(15));
  });

  test('applies category, wallet, type, and custom date filters', () {
    final report = BuildReport(now: () => DateTime(2026, 7, 15))(
      filter: ReportFilter(
        periodType: ReportPeriodType.custom,
        customStart: DateTime(2026, 7, 10),
        customEnd: DateTime(2026, 7, 11),
        categoryId: 'food',
        accountId: LegacyAccountIds.cash,
        transactionType: TransactionType.expense,
      ),
      transactions: [
        _transaction(
          id: 'included',
          amount: Money.fromMajor(300),
          type: TransactionType.expense,
          categoryId: 'food',
          accountId: LegacyAccountIds.cash,
          date: DateTime(2026, 7, 10),
        ),
        _transaction(
          id: 'wrong-wallet',
          amount: Money.fromMajor(100),
          type: TransactionType.expense,
          categoryId: 'food',
          accountId: LegacyAccountIds.instaPay,
          date: DateTime(2026, 7, 10),
        ),
        _transaction(
          id: 'wrong-type',
          amount: Money.fromMajor(100),
          type: TransactionType.income,
          categoryId: 'food',
          accountId: LegacyAccountIds.cash,
          date: DateTime(2026, 7, 10),
        ),
      ],
    );

    expect(report.summary.transactionCount, 1);
    expect(report.summary.totalExpense, Money.fromMajor(300));
    expect(report.summary.totalIncome, Money.fromMajor(0));
  });

  test('handles zero previous totals without division by zero', () {
    final report = BuildReport(now: () => DateTime(2026, 7, 15))(
      filter: const ReportFilter(),
      transactions: [
        _transaction(
          id: 'expense',
          amount: Money.fromMajor(300),
          type: TransactionType.expense,
          categoryId: 'food',
          date: DateTime(2026, 7, 10),
        ),
      ],
    );

    expect(report.summary.comparison.previousExpense, Money.fromMajor(0));
    expect(report.summary.comparison.changePercentage, 100);
  });

  test('trend points stay aligned to days after a daylight-saving change', () {
    // April 2026 springs forward on the 24th in Egypt. Stepping with
    // Duration(days: 1) used to drift off midnight and drop later days.
    final report = BuildReport(now: () => DateTime(2026, 5, 3))(
      transactions: [
        _transaction(
          id: 'late-april',
          amount: Money.fromMajor(75),
          type: TransactionType.expense,
          categoryId: 'food',
          date: DateTime(2026, 4, 28),
        ),
      ],
      filter: const ReportFilter(periodType: ReportPeriodType.previousMonth),
    );

    expect(report.timeSeries, hasLength(30));
    final point = report.timeSeries.singleWhere(
      (point) => point.expenseAmount.isPositive,
    );
    expect(point.date.day, 28);
    expect(point.expenseAmount, Money.fromMajor(75));
    expect(report.summary.averageDailyExpense, Money.fromMajor(2.5));
  });

  test('a month in progress is compared with the same days, not all of it', () {
    FinancialTransaction spend(int pounds, DateTime date) => _transaction(
      id: '$date',
      amount: Money.fromMajor(pounds),
      type: TransactionType.expense,
      categoryId: 'food',
      date: date,
    );
    final transactions = [
      spend(100, DateTime(2026, 7, 2)),
      // Planned ahead: part of the month, not of the days so far.
      spend(70, DateTime(2026, 7, 28)),
      spend(80, DateTime(2026, 6, 4)),
      spend(900, DateTime(2026, 6, 20)),
    ];

    final running = BuildReport(now: () => DateTime(2026, 7, 5, 20))(
      transactions: transactions,
      filter: const ReportFilter(),
    ).summary;
    expect(running.totalExpense, Money.fromMajor(170));
    expect(running.comparison.previousExpense, Money.fromMajor(80));
    expect(running.comparison.changePercentage, 25);
    expect(running.averageDailyExpense, Money.fromMajor(20));

    // A finished month is compared with the whole calendar month before.
    final finished = BuildReport(now: () => DateTime(2026, 8, 5))(
      transactions: transactions,
      filter: const ReportFilter(periodType: ReportPeriodType.previousMonth),
    ).summary;
    expect(finished.comparison.previousExpense, Money.fromMajor(980));
  });

  test('a long month never compares past the end of a short one', () {
    const filter = ReportFilter();
    final march = filter.resolveDateRange(DateTime(2026, 3, 31));
    expect(
      filter.previousRange(march, elapsedDays: 31),
      ReportDateRange(
        start: DateTime(2026, 2),
        endExclusive: DateTime(2026, 3),
      ),
    );
  });

  test('the trend stops at today, or at the last planned transaction', () {
    FinancialTransaction spend(DateTime date) => _transaction(
      id: '$date',
      amount: Money.fromMajor(10),
      type: TransactionType.expense,
      categoryId: 'food',
      date: date,
    );
    List<DateTime> days(List<FinancialTransaction> transactions) => [
      for (final point in BuildReport(now: () => DateTime(2026, 7, 5, 20))(
        transactions: transactions,
        filter: const ReportFilter(),
      ).timeSeries)
        point.date,
    ];
    expect(days([spend(DateTime(2026, 7, 2))]).last, DateTime(2026, 7, 5));
    expect(
      days([spend(DateTime(2026, 7, 2)), spend(DateTime(2026, 7, 9))]).last,
      DateTime(2026, 7, 9),
    );
  });
}

FinancialTransaction _transaction({
  required String id,
  required Money amount,
  required TransactionType type,
  required String categoryId,
  required DateTime date,
  String? accountId,
}) {
  return FinancialTransaction(
    id: id,
    type: type,
    amount: amount,
    categoryId: categoryId,
    accountId: accountId,
    date: date,
    createdAt: date,
    updatedAt: date,
  );
}
