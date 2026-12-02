import '../../entities/dashboard_summary.dart';
import '../../entities/financial_transaction.dart';
import '../../value_objects/calendar_week.dart';
import '../../value_objects/money.dart';

class BuildDashboardSummary {
  const BuildDashboardSummary({this._now, this._firstWeekday});

  final DateTime Function()? _now;

  /// Provides the first day of the week (DECISIONS D-011); Monday when not
  /// provided.
  final int Function()? _firstWeekday;

  DashboardSummary call(Iterable<FinancialTransaction> transactions) {
    final now = _now?.call() ?? DateTime.now();
    final firstWeekday = _firstWeekday?.call() ?? DateTime.monday;
    final weekStart = startOfWeek(now, firstWeekday: firstWeekday);
    final weekEnd = startOfNextWeek(now, firstWeekday: firstWeekday);
    return DashboardSummary(
      today: _sumFor(transactions, (transaction) {
        return _isSameDay(transaction.date, now);
      }),
      // Week bounds are computed once, not per transaction.
      week: _sumFor(transactions, (transaction) {
        final date = transaction.date;
        return !date.isBefore(weekStart) && date.isBefore(weekEnd);
      }),
      month: _sumFor(transactions, (transaction) {
        return _isSameMonth(transaction.date, now);
      }),
    );
  }

  DashboardPeriodTotals _sumFor(
    Iterable<FinancialTransaction> transactions,
    bool Function(FinancialTransaction transaction) test,
  ) {
    var income = Money.zero;
    var expense = Money.zero;
    for (final transaction in transactions.where(test)) {
      income += transaction.incomeEffect;
      expense += transaction.expenseEffect;
    }
    return DashboardPeriodTotals(income: income, expense: expense);
  }
}

bool _isSameDay(DateTime left, DateTime right) {
  return left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;
}

bool _isSameMonth(DateTime left, DateTime right) {
  return left.year == right.year && left.month == right.month;
}
