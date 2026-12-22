import '../../entities/financial_transaction.dart';
import '../../entities/report_filter.dart';
import '../../entities/report_summary.dart';
import '../../entities/transaction_type.dart';
import '../../value_objects/money.dart';

/// Aggregates filtered local transactions into report-ready summaries.
class BuildReport {
  const BuildReport({this._now, this._firstWeekday});

  final DateTime Function()? _now;

  /// Provides the first day of the week for "this week" ranges
  /// (DECISIONS D-011); Monday when not provided.
  final int Function()? _firstWeekday;

  ReportData call({
    required Iterable<FinancialTransaction> transactions,
    required ReportFilter filter,
  }) {
    final now = _now?.call() ?? DateTime.now();
    final range = filter.resolveDateRange(
      now,
      firstWeekday: _firstWeekday?.call() ?? DateTime.monday,
    );
    final currentTransactions = _filterTransactions(
      transactions,
      filter: filter,
      range: range,
    );
    // While the period is still running, averages and the comparison cover
    // the days so far (DECISIONS D-044).
    final elapsed = range.contains(now)
        ? ReportDateRange(
            start: range.start,
            endExclusive: DateTime(now.year, now.month, now.day + 1),
          )
        : range;
    final previousTransactions = _filterTransactions(
      transactions,
      filter: filter,
      range: filter.previousRange(
        range,
        elapsedDays: elapsed == range ? null : elapsed.dayCount,
      ),
    );
    final totalIncome = _sumType(
      currentTransactions,
      TransactionType.income,
    );
    final totalExpense = _sumType(
      currentTransactions,
      TransactionType.expense,
    );
    final expenseSoFar = elapsed == range
        ? totalExpense
        : _sumType(
            currentTransactions.where((t) => elapsed.contains(t.date)),
            TransactionType.expense,
          );
    final previousExpense = _sumType(
      previousTransactions,
      TransactionType.expense,
    );
    final categorySummaries = _buildCategorySummaries(
      currentTransactions,
      totalExpense: totalExpense,
      totalIncome: totalIncome,
    );
    final comparison = ReportComparisonSummary(
      previousExpense: previousExpense,
      changeAmount: expenseSoFar - previousExpense,
      changePercentage: _changePercentage(
        current: expenseSoFar,
        previous: previousExpense,
      ),
    );

    return ReportData(
      filter: filter,
      range: range,
      transactions: currentTransactions,
      summary: ReportSummary(
        totalIncome: totalIncome,
        totalExpense: totalExpense,
        netBalance: totalIncome - totalExpense,
        transactionCount: currentTransactions.length,
        averageDailyExpense: Money.minor(
          (expenseSoFar.minorUnits / elapsed.dayCount).round(),
        ),
        highestExpenseTransaction: _highestExpense(currentTransactions),
        highestSpendingCategory: categorySummaries
            .where((summary) => summary.expenseAmount.isPositive)
            .firstOrNull,
        comparison: comparison,
      ),
      categorySummaries: categorySummaries,
      timeSeries: _buildTimeSeries(currentTransactions, range, elapsed),
    );
  }

  List<FinancialTransaction> _filterTransactions(
    Iterable<FinancialTransaction> transactions, {
    required ReportFilter filter,
    required ReportDateRange range,
  }) {
    return transactions
        .where(
          (transaction) =>
              range.contains(transaction.date) &&
              (filter.categoryId == null ||
                  transaction.categoryId == filter.categoryId) &&
              (filter.accountId == null ||
                  transaction.accountId == filter.accountId) &&
              (filter.transactionType == null ||
                  transaction.type == filter.transactionType),
        )
        .toList(growable: false);
  }

  List<CategorySpendingSummary> _buildCategorySummaries(
    Iterable<FinancialTransaction> transactions, {
    required Money totalExpense,
    required Money totalIncome,
  }) {
    final byCategory = <String, ({Money income, Money expense})>{};
    for (final transaction in transactions) {
      final current =
          byCategory[transaction.categoryId] ??
          (income: Money.zero, expense: Money.zero);
      byCategory[transaction.categoryId] = (
        income: current.income + transaction.incomeEffect,
        expense: current.expense + transaction.expenseEffect,
      );
    }

    final summaries =
        byCategory.entries.map((entry) {
          return CategorySpendingSummary(
            categoryId: entry.key,
            expenseAmount: entry.value.expense,
            incomeAmount: entry.value.income,
            expenseRatio: entry.value.expense.ratioTo(totalExpense),
            incomeRatio: entry.value.income.ratioTo(totalIncome),
          );
        }).toList()..sort((left, right) {
          final expenseComparison = right.expenseAmount.compareTo(
            left.expenseAmount,
          );
          if (expenseComparison != 0) {
            return expenseComparison;
          }
          return right.incomeAmount.compareTo(left.incomeAmount);
        });
    return List<CategorySpendingSummary>.unmodifiable(summaries);
  }

  List<TimeSeriesPoint> _buildTimeSeries(
    Iterable<FinancialTransaction> transactions,
    ReportDateRange range,
    ReportDateRange elapsed,
  ) {
    final totalsByDay = <DateTime, ({Money income, Money expense})>{};
    for (final transaction in transactions) {
      final day = DateTime(
        transaction.date.year,
        transaction.date.month,
        transaction.date.day,
      );
      final current =
          totalsByDay[day] ?? (income: Money.zero, expense: Money.zero);
      totalsByDay[day] = (
        income: current.income + transaction.incomeEffect,
        expense: current.expense + transaction.expenseEffect,
      );
    }

    // Days that have not come yet would draw as days without spending; they
    // appear only up to the last transaction planned ahead.
    final last = range.dayAt(elapsed.dayCount - 1);
    final end = totalsByDay.keys.fold(last, (a, b) => b.isAfter(a) ? b : a);
    final dayCount = ReportDateRange(
      start: range.start,
      endExclusive: DateTime(end.year, end.month, end.day + 1),
    ).dayCount;

    return List<TimeSeriesPoint>.generate(dayCount, (index) {
      final day = range.dayAt(index);
      final totals =
          totalsByDay[day] ?? (income: Money.zero, expense: Money.zero);
      return TimeSeriesPoint(
        date: day,
        incomeAmount: totals.income,
        expenseAmount: totals.expense,
      );
    }, growable: false);
  }

  Money _sumType(
    Iterable<FinancialTransaction> transactions,
    TransactionType type,
  ) {
    // Refunds lower spending; they are never counted as income.
    return transactions.fold<Money>(
      Money.zero,
      (sum, transaction) =>
          sum +
          (type == TransactionType.income
              ? transaction.incomeEffect
              : transaction.expenseEffect),
    );
  }

  FinancialTransaction? _highestExpense(
    Iterable<FinancialTransaction> transactions,
  ) {
    FinancialTransaction? highest;
    for (final transaction in transactions) {
      if (transaction.type != TransactionType.expense || transaction.isRefund) {
        continue;
      }
      if (highest == null || transaction.amount > highest.amount) {
        highest = transaction;
      }
    }
    return highest;
  }

  double _changePercentage({
    required Money current,
    required Money previous,
  }) {
    if (previous.isZero) {
      return current.isZero ? 0 : 100;
    }
    return (current - previous).ratioTo(previous) * 100;
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    for (final value in this) {
      return value;
    }
    return null;
  }
}
