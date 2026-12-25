import '../../entities/debt.dart';
import '../../entities/recurring_payment.dart';
import '../../entities/transaction_type.dart';
import '../../value_objects/money.dart';
import '../recurring/recurrence_schedule.dart';

const _circlePrefix = 'circle_';

/// Whether a rule comes from [circleRules] rather than from the user's bills.
bool isCircleRule(RecurringPayment rule) => rule.id.startsWith(_circlePrefix);

/// Due date of [turn], counted from 1.
DateTime circleTurnDate(MoneyCircle circle, int turn) =>
    RecurrenceSchedule.occurrenceAt(_schedule(circle), turn - 1);

/// First due date of a circle in which [turnsPaid] turns are over and the
/// next one is due on [next].
DateTime circleStartDate({
  required DateTime next,
  required int turnsPaid,
  required RecurrenceFrequency frequency,
}) => circleTurnDate(
  MoneyCircle(
    installment: Money.zero,
    turnCount: MoneyCircle.minTurns,
    myTurn: 1,
    startDate: next,
    frequency: frequency,
  ),
  1 - turnsPaid,
);

/// What is still to be paid to and collected from [debts] that are money
/// circles, as bill rules: the outlook, the calendar and the reminders then
/// treat a turn like any other due date. The rules are never stored and
/// never create a transaction.
List<RecurringPayment> circleRules(Iterable<Debt> debts) => [
  for (final debt in debts)
    if (debt.circle case final circle? when !debt.isArchived) ...[
      if (debt.turnsPaid < circle.turnCount)
        _schedule(
          circle,
          id: '$_circlePrefix${debt.id}',
          title: debt.personName,
          // Keeps the original day of the month (31 → 28 → 31).
          paidTurns: debt.turnsPaid,
        ),
      if (!debt.isPayoutReceived)
        RecurringPayment(
          id: '$_circlePrefix${debt.id}_payout',
          title: debt.personName,
          type: TransactionType.income,
          amount: circle.payout,
          categoryId: '',
          frequency: circle.frequency,
          startDate: circleTurnDate(circle, circle.myTurn),
          occurrenceLimit: 1,
          createdAt: debt.createdAt,
          updatedAt: debt.updatedAt,
        ),
    ],
];

RecurringPayment _schedule(
  MoneyCircle circle, {
  String id = _circlePrefix,
  String title = '',
  int paidTurns = 0,
}) {
  final rule = RecurringPayment(
    id: id,
    title: title,
    type: TransactionType.expense,
    amount: circle.installment,
    categoryId: '',
    frequency: circle.frequency,
    startDate: circle.startDate,
    occurrenceLimit: circle.turnCount,
    createdAt: circle.startDate,
    updatedAt: circle.startDate,
  );
  return paidTurns == 0
      ? rule
      : rule.copyWith(
          skippedDates: [
            for (var turn = 0; turn < paidTurns; turn++)
              RecurrenceSchedule.occurrenceAt(rule, turn),
          ],
        );
}
