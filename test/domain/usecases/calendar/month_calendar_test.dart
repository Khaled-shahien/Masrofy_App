import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/recurring_payment.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/calendar/month_calendar.dart';
import 'package:masrofy/domain/usecases/recurring/recurrence_schedule.dart';
import 'package:masrofy/domain/value_objects/money.dart';

FinancialTransaction _tx(
  String id,
  DateTime date,
  int minor, {
  TransactionType type = TransactionType.expense,
  String? recurringId,
}) => FinancialTransaction(
  id: id,
  type: type,
  amount: Money.minor(minor),
  categoryId: 'expense_other',
  date: date,
  recurringId: recurringId,
  createdAt: date,
  updatedAt: date,
);

RecurringPayment _rule({
  String id = 'rent',
  DateTime? start,
  bool paused = false,
  List<DateTime> skipped = const [],
  RecurrenceFrequency frequency = RecurrenceFrequency.monthly,
}) => RecurringPayment(
  id: id,
  title: id,
  type: TransactionType.expense,
  amount: const Money.minor(500000),
  categoryId: 'expense_other',
  frequency: frequency,
  startDate: start ?? DateTime(2026, 1, 31),
  isPaused: paused,
  skippedDates: skipped,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  final today = DateTime(2026, 11, 15, 18);

  test('weeks start on Saturday and cover the whole month', () {
    final calendar = buildMonthCalendar(
      month: DateTime(2026, 11, 20),
      transactions: const [],
      rules: const [],
      today: today,
    );
    expect(calendar.month, DateTime(2026, 11));
    // 1 Nov 2026 is a Sunday → one leading day (Sat 31 Oct).
    final firstWeek = calendar.weeks.first;
    expect(firstWeek.first.date, DateTime(2026, 10, 31));
    expect(firstWeek.first.inMonth, isFalse);
    expect(firstWeek[1].date, DateTime(2026, 11));
    for (final week in calendar.weeks) {
      expect(week, hasLength(7));
      expect(week.first.date.weekday, DateTime.saturday);
    }
    final inMonth = calendar.weeks.expand((w) => w).where((d) => d.inMonth);
    expect(inMonth, hasLength(30));
    expect(calendar.dayOf(today)!.isToday, isTrue);
  });

  test('other first weekdays are honored', () {
    final calendar = buildMonthCalendar(
      month: DateTime(2026, 11),
      transactions: const [],
      rules: const [],
      today: today,
      firstWeekday: DateTime.monday,
    );
    expect(calendar.weeks.first.first.date, DateTime(2026, 10, 26));
  });

  test('daily and monthly totals count only that month exactly', () {
    final calendar = buildMonthCalendar(
      month: DateTime(2026, 11),
      transactions: [
        _tx('a', DateTime(2026, 11, 3, 9), 12050),
        _tx('b', DateTime(2026, 11, 3, 20), 4950),
        _tx('c', DateTime(2026, 11, 3), 900000, type: TransactionType.income),
        // Shown in the grid's leading day but not in the month totals.
        _tx('d', DateTime(2026, 10, 31), 100),
        _tx('e', DateTime(2026, 12, 2), 100),
      ],
      rules: const [],
      today: today,
    );
    final day = calendar.dayOf(DateTime(2026, 11, 3))!;
    expect(day.expense, const Money.minor(17000));
    expect(day.income, const Money.minor(900000));
    expect(day.transactions.map((t) => t.id), ['b', 'a', 'c']);
    expect(calendar.expense, const Money.minor(17000));
    expect(calendar.income, const Money.minor(900000));
    expect(calendar.net, const Money.minor(883000));
    expect(calendar.weeks.first.first.transactions.single.id, 'd');
  });

  test('bill dues are clamped, and marked paid, skipped or overdue', () {
    final rule = _rule(skipped: [DateTime(2026, 2, 28)]);
    final paidId = RecurrenceSchedule.transactionIdFor(
      rule.id,
      DateTime(2026, 3, 31),
    );
    final feb = buildMonthCalendar(
      month: DateTime(2026, 2),
      transactions: const [],
      rules: [rule],
      today: today,
    );
    // 31 Jan rent falls on the last day of February.
    expect(
      feb.dayOf(DateTime(2026, 2, 28))!.bills.single.state,
      CalendarDueState.skipped,
    );

    final march = buildMonthCalendar(
      month: DateTime(2026, 3),
      transactions: [
        _tx(paidId, DateTime(2026, 3, 31), 500000, recurringId: rule.id),
      ],
      rules: [rule],
      today: today,
    );
    expect(
      march.dayOf(DateTime(2026, 3, 31))!.bills.single.state,
      CalendarDueState.paid,
    );

    final october = buildMonthCalendar(
      month: DateTime(2026, 10),
      transactions: const [],
      rules: [rule],
      today: today,
    );
    final overdue = october.dayOf(DateTime(2026, 10, 31))!;
    expect(overdue.bills.single.state, CalendarDueState.overdue);
    expect(overdue.openBills, hasLength(1));

    final december = buildMonthCalendar(
      month: DateTime(2026, 12),
      transactions: const [],
      rules: [rule],
      today: today,
    );
    expect(
      december.dayOf(DateTime(2026, 12, 31))!.bills.single.state,
      CalendarDueState.due,
    );
  });

  test('paused rules keep paid history but show nothing to pay', () {
    final rule = _rule(
      id: 'gym',
      start: DateTime(2026, 11),
      frequency: RecurrenceFrequency.weekly,
      paused: true,
    );
    final paidId = RecurrenceSchedule.transactionIdFor(
      rule.id,
      DateTime(2026, 11, 8),
    );
    final calendar = buildMonthCalendar(
      month: DateTime(2026, 11),
      transactions: [_tx(paidId, DateTime(2026, 11, 8), 100)],
      rules: [rule],
      today: today,
    );
    final dues = calendar.weeks
        .expand((w) => w)
        .expand((d) => d.bills)
        .toList();
    expect(dues.single.date, DateTime(2026, 11, 8));
    expect(dues.single.state, CalendarDueState.paid);
  });

  test('a DST change day keeps entries on their own day', () {
    // Egypt springs forward on the last Friday of April.
    final calendar = buildMonthCalendar(
      month: DateTime(2026, 4),
      transactions: [_tx('x', DateTime(2026, 4, 24, 1), 100)],
      rules: [
        _rule(
          id: 'w',
          start: DateTime(2026, 4, 3),
          frequency: RecurrenceFrequency.weekly,
        ),
      ],
      today: today,
    );
    final days = calendar.weeks.expand((w) => w).toList();
    expect(days.map((d) => d.date).toSet(), hasLength(days.length));
    final friday = calendar.dayOf(DateTime(2026, 4, 24))!;
    expect(friday.transactions.single.id, 'x');
    expect(friday.bills.single.date, DateTime(2026, 4, 24));
  });
}
