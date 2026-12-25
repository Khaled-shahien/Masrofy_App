import 'package:equatable/equatable.dart';

import '../../entities/account.dart';
import '../../entities/account_movement.dart';
import '../../entities/debt.dart';
import '../../entities/financial_transaction.dart';
import '../../value_objects/money.dart';

/// The money held at the end of a month, or now for the current one.
class BalancePoint extends Equatable {
  const BalancePoint({required this.month, required this.net});

  /// First day of the month.
  final DateTime month;

  /// Same rule as `AccountsOverview.netPosition`: money in the counted
  /// accounts less what is owed on cards.
  final Money net;

  @override
  List<Object?> get props => [month, net];
}

/// Months shown, the current one included.
const balanceHistoryMonths = 12;

/// The net position at the end of each month since the first record, at most
/// [balanceHistoryMonths] of them; the last point equals today's figure.
///
/// Opening balances count from the start: the app does not know what an
/// account held before it was added. Accounts archived since are left out of
/// every month, so one line always compares the same accounts.
List<BalancePoint> buildBalanceHistory({
  required Iterable<Account> accounts,
  required Iterable<FinancialTransaction> transactions,
  required DateTime now,
  Iterable<AccountMovement> movements = const [],
  Iterable<Debt> debts = const [],
}) {
  // Months are numbered so that arithmetic on them needs no dates.
  int number(DateTime date) => date.year * 12 + date.month - 1;
  final current = number(now);
  final oldest = current - balanceHistoryMonths + 1;

  final counted = {
    for (final account in accounts)
      if (!account.isArchived &&
          (account.kind.isLiability || account.includeInTotal))
        account.id: account,
  };
  if (counted.isEmpty) {
    return const [];
  }

  // Change of each account per month; older activity joins the first month
  // and future-dated activity the current one, like today's balances.
  final changes = <int, Map<String, int>>{};
  int? first;
  void add(String? accountId, Money amount, DateTime date) {
    if (accountId == null || !counted.containsKey(accountId)) {
      return;
    }
    final month = number(date);
    if (first == null || month < first!) {
      first = month;
    }
    final slot = changes.putIfAbsent(month.clamp(oldest, current), () => {});
    slot[accountId] = (slot[accountId] ?? 0) + amount.minorUnits;
  }

  for (final transaction in transactions) {
    add(transaction.accountId, transaction.balanceEffect, transaction.date);
  }
  for (final movement in movements) {
    add(movement.toAccountId, movement.amount, movement.date);
    add(movement.fromAccountId, -movement.amount, movement.date);
  }
  for (final debt in debts) {
    for (final entry in debt.entries) {
      add(entry.accountId, debt.accountEffectOf(entry), entry.date);
    }
  }
  if (first == null) {
    return const [];
  }

  final balances = {
    for (final account in counted.values)
      account.id: account.openingBalance.minorUnits,
  };
  final points = <BalancePoint>[];
  for (var month = first!.clamp(oldest, current); month <= current; month++) {
    changes[month]?.forEach((id, change) {
      balances[id] = balances[id]! + change;
    });
    var net = 0;
    for (final MapEntry(key: id, value: balance) in balances.entries) {
      // Money left on a card is not cash; only its debt counts.
      if (!counted[id]!.kind.isLiability || balance < 0) {
        net += balance;
      }
    }
    points.add(
      BalancePoint(
        month: DateTime(month ~/ 12, month % 12 + 1),
        net: Money.minor(net),
      ),
    );
  }
  return points;
}
