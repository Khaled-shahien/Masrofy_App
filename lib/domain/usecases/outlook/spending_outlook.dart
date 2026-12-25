import 'package:equatable/equatable.dart';

import '../../entities/account.dart';
import '../../entities/financial_transaction.dart';
import '../../entities/recurring_payment.dart';
import '../../entities/transaction_type.dart';
import '../../value_objects/money.dart';
import '../accounts/account_balances.dart';
import '../recurring/recurrence_schedule.dart';

/// One expected bill or income, with the money left once it happened.
class OutlookEvent extends Equatable {
  const OutlookEvent({
    required this.rule,
    required this.dueDate,
    required this.balanceAfter,
    required this.isOverdue,
  });

  final RecurringPayment rule;
  final DateTime dueDate;

  /// Spendable money after this event, before any everyday spending.
  final Money balanceAfter;

  /// Overdue bills are assumed to be paid today.
  final bool isOverdue;

  bool get isIncome => rule.type == TransactionType.income;

  /// Change to the spendable money: + for income.
  Money get effect => isIncome ? rule.amount : -rule.amount;

  @override
  List<Object?> get props => [rule, dueDate, balanceAfter, isOverdue];
}

/// What can still be spent until the next income or the end of the month
/// (DECISIONS D-045).
class SpendingOutlook extends Equatable {
  const SpendingOutlook({
    required this.spendable,
    required this.committed,
    required this.lastDay,
    required this.daysLeft,
    required this.nextIncome,
    required this.spentToday,
    required this.dayLimit,
    required this.usualPerDay,
    required this.events,
  });

  /// Money in accounts used for daily spending.
  final Money spendable;

  /// Unpaid bills due up to and including [lastDay].
  final Money committed;

  /// Last day the money has to last: the day before the next expected
  /// income, or the last day of the month.
  final DateTime lastDay;

  /// Days from today to [lastDay], both included; at least 1.
  final int daysLeft;

  /// The income that ends the period, or `null` when the month does.
  final RecurringPayment? nextIncome;

  /// Everyday spending recorded today (bills are in [committed] instead).
  final Money spentToday;

  /// Whole pounds that can be spent today; zero when bills need it all.
  final Money dayLimit;

  /// Average everyday spending per day over the last 30 days, or `null`
  /// with less than a week of records.
  final Money? usualPerDay;

  /// Expected bills and income of the next [outlookDays] days.
  final List<OutlookEvent> events;

  /// Money not needed for bills. Negative means bills exceed the money.
  Money get free => spendable - committed;

  bool get isShort => free.isNegative;

  /// What is left of today's share; negative when it was exceeded.
  Money get leftToday => dayLimit - spentToday;

  /// Share of today's limit already used, 0 or more.
  double get usedToday => dayLimit.isPositive
      ? spentToday.ratioTo(dayLimit).clamp(0, double.infinity).toDouble()
      : spentToday.isPositive
      ? 1
      : 0;

  /// Money expected to be left on [lastDay] when spending goes on as usual.
  Money? get expectedAtEnd {
    final usual = usualPerDay;
    if (usual == null) {
      return null;
    }
    // Today already has its real spending; estimate only what may follow.
    final restOfToday = usual - spentToday;
    return free -
        (restOfToday.isPositive ? restOfToday : Money.zero) -
        Money.minor(usual.minorUnits * (daysLeft - 1));
  }

  /// The first event that leaves less than nothing, if any.
  OutlookEvent? get firstShortage {
    for (final event in events) {
      if (event.balanceAfter.isNegative) {
        return event;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [
    spendable,
    committed,
    lastDay,
    daysLeft,
    nextIncome,
    spentToday,
    dayLimit,
    usualPerDay,
    events,
  ];
}

/// How far ahead [SpendingOutlook.events] looks.
const outlookDays = 30;

/// Overdue bills older than this are ignored: a rule nobody has marked for
/// months is forgotten bookkeeping, not money about to leave.
const outlookOverdueDays = 31;

/// Everyday money: cash, wallets, bank and debit cards counted in the total.
/// Savings are put aside on purpose and card debt is not cash.
bool isSpendableAccount(Account account) =>
    !account.isArchived &&
    account.includeInTotal &&
    account.kind != AccountKind.savings &&
    !account.kind.isLiability;

/// Computes the outlook, or returns `null` when no account can be spent
/// from. Pure: every figure comes from recorded data and calendar days.
SpendingOutlook? buildSpendingOutlook({
  required AccountsOverview overview,
  required Iterable<RecurringPayment> rules,
  required Iterable<FinancialTransaction> transactions,
  required DateTime now,
}) {
  final accounts = <String>{};
  var spendable = Money.zero;
  for (final balance in overview.balances) {
    if (isSpendableAccount(balance.account)) {
      accounts.add(balance.account.id);
      spendable += balance.balance;
    }
  }
  if (accounts.isEmpty) {
    return null;
  }

  final today = RecurrenceSchedule.dateOnly(now);
  final tomorrow = _addDays(today, 1);
  final monthAgo = _addDays(today, -30);

  final paidIds = <String>{};
  var spentToday = Money.zero;
  var spentBefore = Money.zero;
  DateTime? firstRecord;
  for (final transaction in transactions) {
    if (transaction.recurringId != null) {
      paidIds.add(transaction.id);
      continue;
    }
    final date = transaction.date;
    if (date.isBefore(monthAgo) || !date.isBefore(tomorrow)) {
      if (date.isBefore(monthAgo)) {
        firstRecord = monthAgo;
      }
      continue;
    }
    if (firstRecord == null || date.isBefore(firstRecord)) {
      firstRecord = date;
    }
    if (!accounts.contains(transaction.accountId)) {
      continue;
    }
    if (date.isBefore(today)) {
      spentBefore += transaction.expenseEffect;
    } else {
      spentToday += transaction.expenseEffect;
    }
  }
  if (spentToday.isNegative) {
    spentToday = Money.zero; // a refund is not negative spending
  }

  final due = _openOccurrences(
    rules: rules,
    paidIds: paidIds,
    from: _addDays(today, -outlookOverdueDays),
    until: _addDays(today, outlookDays),
  );

  // The period ends the day before money comes in, or with the month.
  final monthEnd = DateTime(today.year, today.month + 1, 0);
  RecurringPayment? nextIncome;
  var lastDay = monthEnd;
  for (final item in due) {
    if (item.rule.type == TransactionType.income && item.date.isAfter(today)) {
      nextIncome = item.rule;
      lastDay = _addDays(item.date, -1);
      break; // sorted by date
    }
  }
  final daysLeft = _daysBetween(today, lastDay) + 1;

  var committed = Money.zero;
  var running = spendable;
  final events = <OutlookEvent>[];
  for (final item in due) {
    final isIncome = item.rule.type == TransactionType.income;
    final isOverdue = item.date.isBefore(today);
    if (isIncome && isOverdue) {
      continue; // money that never came is not counted on
    }
    if (!isIncome && !item.date.isAfter(lastDay)) {
      committed += item.rule.amount;
    }
    running += isIncome ? item.rule.amount : -item.rule.amount;
    events.add(
      OutlookEvent(
        rule: item.rule,
        dueDate: item.date,
        balanceAfter: running,
        isOverdue: isOverdue,
      ),
    );
  }

  // Today's limit comes from the money at the start of the day, so it does
  // not shrink while it is being spent.
  final share =
      (spendable + spentToday - committed).minorUnits ~/
      daysLeft ~/
      Money.minorPerMajor;
  final dayLimit = share > 0
      ? Money.minor(share * Money.minorPerMajor)
      : Money.zero;

  final recordedDays = firstRecord == null
      ? 0
      : _daysBetween(RecurrenceSchedule.dateOnly(firstRecord), today);
  final usualPerDay = recordedDays < 7
      ? null
      : Money.minor(
          spentBefore.isPositive ? spentBefore.minorUnits ~/ recordedDays : 0,
        );

  return SpendingOutlook(
    spendable: spendable,
    committed: committed,
    lastDay: lastDay,
    daysLeft: daysLeft,
    nextIncome: nextIncome,
    spentToday: spentToday,
    dayLimit: dayLimit,
    usualPerDay: usualPerDay,
    events: List.unmodifiable(events),
  );
}

/// Unpaid, unskipped due dates in `[from, until]`, by date then title.
List<({RecurringPayment rule, DateTime date})> _openOccurrences({
  required Iterable<RecurringPayment> rules,
  required Set<String> paidIds,
  required DateTime from,
  required DateTime until,
}) {
  final result = <({RecurringPayment rule, DateTime date})>[];
  for (final rule in rules) {
    if (rule.isPaused) {
      continue;
    }
    final skipped = rule.skippedDates.map(RecurrenceSchedule.dateOnly).toSet();
    for (final date in RecurrenceSchedule.occurrencesUntil(rule, until)) {
      if (date.isBefore(from) ||
          skipped.contains(date) ||
          paidIds.contains(
            RecurrenceSchedule.transactionIdFor(rule.id, date),
          )) {
        continue;
      }
      result.add((rule: rule, date: date));
    }
  }
  return result..sort((a, b) {
    final byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.rule.title.compareTo(b.rule.title);
  });
}

DateTime _addDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

/// Whole calendar days; UTC dates keep DST out of the difference.
int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
