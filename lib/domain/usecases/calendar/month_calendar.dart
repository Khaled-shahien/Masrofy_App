import 'package:equatable/equatable.dart';

import '../../entities/financial_transaction.dart';
import '../../entities/recurring_payment.dart';
import '../../value_objects/money.dart';
import '../debts/circle_schedule.dart';
import '../recurring/recurrence_schedule.dart';

/// Where one due date of a recurring payment stands.
enum CalendarDueState { paid, skipped, overdue, due }

/// One occurrence of a recurring payment on a calendar day.
class CalendarBillDue extends Equatable {
  const CalendarBillDue({
    required this.rule,
    required this.date,
    required this.state,
  });

  final RecurringPayment rule;
  final DateTime date;
  final CalendarDueState state;

  @override
  List<Object?> get props => [rule.id, date, state];
}

class CalendarDay extends Equatable {
  const CalendarDay({
    required this.date,
    required this.inMonth,
    required this.isToday,
    this.income = Money.zero,
    this.expense = Money.zero,
    this.transactions = const [],
    this.bills = const [],
  });

  final DateTime date;

  /// False for the leading/trailing days of neighbouring months.
  final bool inMonth;
  final bool isToday;
  final Money income;
  final Money expense;

  /// Newest first, as in the activity list.
  final List<FinancialTransaction> transactions;
  final List<CalendarBillDue> bills;

  /// Bills still to pay (overdue or due); paid and skipped ones excluded.
  List<CalendarBillDue> get openBills => [
    for (final bill in bills)
      if (bill.state == CalendarDueState.due ||
          bill.state == CalendarDueState.overdue)
        bill,
  ];

  bool get isEmpty => transactions.isEmpty && bills.isEmpty;

  @override
  List<Object?> get props => [
    date,
    inMonth,
    isToday,
    income,
    expense,
    transactions,
    bills,
  ];
}

class MonthCalendar extends Equatable {
  const MonthCalendar({
    required this.month,
    required this.weeks,
    required this.income,
    required this.expense,
  });

  /// First day of the month.
  final DateTime month;

  /// Whole weeks covering the month, each exactly 7 days.
  final List<List<CalendarDay>> weeks;
  final Money income;
  final Money expense;

  Money get net => income - expense;

  CalendarDay? dayOf(DateTime date) {
    final wanted = RecurrenceSchedule.dateOnly(date);
    for (final week in weeks) {
      for (final day in week) {
        if (day.inMonth && day.date == wanted) {
          return day;
        }
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [month, weeks, income, expense];
}

/// Builds a month grid from transactions and recurring payments. Pure:
/// dates are local calendar days built with calendar arithmetic, so DST
/// changes never move an entry to another day.
///
/// [firstWeekday] uses [DateTime.weekday] numbering (1 = Monday …
/// 7 = Sunday); Egypt starts the week on Saturday (6).
///
/// Due dates come from [RecurrenceSchedule]; paid means a transaction
/// with the occurrence's deterministic ID exists (DECISIONS D-030), and
/// paused rules show no future dues. Totals cover the month only, never
/// the neighbouring days shown to fill the grid.
MonthCalendar buildMonthCalendar({
  required DateTime month,
  required Iterable<FinancialTransaction> transactions,
  required Iterable<RecurringPayment> rules,
  required DateTime today,
  int firstWeekday = DateTime.saturday,
}) {
  final first = DateTime(month.year, month.month);
  final last = DateTime(month.year, month.month + 1, 0);
  final todayDate = RecurrenceSchedule.dateOnly(today);
  final lead = (first.weekday - firstWeekday) % 7;
  final gridStart = DateTime(first.year, first.month, first.day - lead);
  final cells = lead + last.day;
  final dayCount = ((cells + 6) ~/ 7) * 7;
  final gridEnd = DateTime(
    gridStart.year,
    gridStart.month,
    gridStart.day + dayCount - 1,
  );

  final gridEndExclusive = DateTime(
    gridEnd.year,
    gridEnd.month,
    gridEnd.day + 1,
  );
  final byDay = <DateTime, List<FinancialTransaction>>{};
  final ids = <String>{};
  for (final transaction in transactions) {
    ids.add(transaction.id);
    // Cheap bounds check first; only grid days need a local date.
    if (transaction.date.isBefore(gridStart) ||
        !transaction.date.isBefore(gridEndExclusive)) {
      continue;
    }
    final day = RecurrenceSchedule.dateOnly(transaction.date);
    if (day.isBefore(gridStart) || day.isAfter(gridEnd)) {
      continue;
    }
    (byDay[day] ??= []).add(transaction);
  }

  final billsByDay = <DateTime, List<CalendarBillDue>>{};
  for (final rule in rules) {
    final skipped = rule.skippedDates.map(RecurrenceSchedule.dateOnly).toSet();
    for (final date in RecurrenceSchedule.occurrencesUntil(rule, gridEnd)) {
      if (date.isBefore(gridStart)) {
        continue;
      }
      final paid = ids.contains(
        RecurrenceSchedule.transactionIdFor(rule.id, date),
      );
      final state = paid
          ? CalendarDueState.paid
          : skipped.contains(date)
          // The turns of a money circle that were paid are not due either.
          ? (isCircleRule(rule)
                ? CalendarDueState.paid
                : CalendarDueState.skipped)
          : date.isBefore(todayDate)
          ? CalendarDueState.overdue
          : CalendarDueState.due;
      // A paused rule keeps its history but shows nothing still to pay.
      if (rule.isPaused &&
          (state == CalendarDueState.due ||
              state == CalendarDueState.overdue)) {
        continue;
      }
      (billsByDay[date] ??= []).add(
        CalendarBillDue(rule: rule, date: date, state: state),
      );
    }
  }

  var monthIncome = Money.zero;
  var monthExpense = Money.zero;
  final days = <CalendarDay>[];
  for (var i = 0; i < dayCount; i++) {
    final date = DateTime(gridStart.year, gridStart.month, gridStart.day + i);
    final inMonth = date.month == first.month && date.year == first.year;
    final entries = (byDay[date] ?? const <FinancialTransaction>[]).toList()
      ..sort((a, b) {
        final byCreation = b.createdAt.compareTo(a.createdAt);
        return byCreation != 0 ? byCreation : a.id.compareTo(b.id);
      });
    var income = Money.zero;
    var expense = Money.zero;
    for (final transaction in entries) {
      income += transaction.incomeEffect;
      expense += transaction.expenseEffect;
    }
    if (inMonth) {
      monthIncome += income;
      monthExpense += expense;
    }
    final bills = (billsByDay[date] ?? const <CalendarBillDue>[]).toList()
      ..sort((a, b) => a.rule.title.compareTo(b.rule.title));
    days.add(
      CalendarDay(
        date: date,
        inMonth: inMonth,
        isToday: date == todayDate,
        income: income,
        expense: expense,
        transactions: List.unmodifiable(entries),
        bills: List.unmodifiable(bills),
      ),
    );
  }

  return MonthCalendar(
    month: first,
    weeks: List.unmodifiable([
      for (var w = 0; w < dayCount; w += 7)
        List<CalendarDay>.unmodifiable(days.sublist(w, w + 7)),
    ]),
    income: monthIncome,
    expense: monthExpense,
  );
}
