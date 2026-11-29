import 'package:equatable/equatable.dart';

import '../../entities/account.dart';
import '../../entities/account_movement.dart';
import '../../entities/debt.dart';
import '../../entities/financial_transaction.dart';
import '../../entities/transaction_type.dart';
import '../../value_objects/money.dart';

/// An account with its computed balance.
class AccountBalance extends Equatable {
  const AccountBalance({required this.account, required this.balance});

  final Account account;

  /// Opening balance plus all recorded activity. Negative on a credit card
  /// means money owed.
  final Money balance;

  /// For credit cards with a limit: how much can still be spent.
  Money? get availableCredit {
    final limit = account.creditLimit;
    if (account.kind != AccountKind.creditCard || limit == null) {
      return null;
    }
    return limit + balance;
  }

  @override
  List<Object?> get props => [account, balance];
}

/// Totals shown on the dashboard and the accounts tab.
class AccountsOverview extends Equatable {
  const AccountsOverview({
    required this.balances,
    required this.available,
    required this.creditCardDebt,
  });

  static const empty = AccountsOverview(
    balances: [],
    available: Money.zero,
    creditCardDebt: Money.zero,
  );

  /// Active accounts first in sort order, then archived ones.
  final List<AccountBalance> balances;

  /// Money the user holds: balances of non-liability, active accounts that
  /// are included in the total. Card debt is never counted as cash
  /// (PHASE_02_PRODUCT_STRATEGY).
  final Money available;

  /// Amount owed on credit cards (positive number).
  final Money creditCardDebt;

  List<AccountBalance> get active =>
      balances.where((b) => !b.account.isArchived).toList(growable: false);

  Money get netPosition => available - creditCardDebt;

  AccountBalance? byId(String id) {
    for (final balance in balances) {
      if (balance.account.id == id) {
        return balance;
      }
    }
    return null;
  }

  /// Sum of active, included balances of [kind].
  Money totalOf(AccountKind kind) => Money.sum(
    active
        .where((b) => b.account.kind == kind && b.account.includeInTotal)
        .map((b) => b.balance),
  );

  @override
  List<Object?> get props => [balances, available, creditCardDebt];
}

/// Computes every account balance in one pass over the activity.
AccountsOverview buildAccountsOverview({
  required Iterable<Account> accounts,
  required Iterable<FinancialTransaction> transactions,
  Iterable<AccountMovement> movements = const [],
  Iterable<Debt> debts = const [],
}) {
  final deltas = <String, int>{};
  void add(String? accountId, Money amount) {
    if (accountId == null) {
      return;
    }
    deltas[accountId] = (deltas[accountId] ?? 0) + amount.minorUnits;
  }

  for (final transaction in transactions) {
    add(
      transaction.accountId,
      switch (transaction.type) {
        TransactionType.income => transaction.amount,
        TransactionType.expense => -transaction.amount,
      },
    );
  }
  for (final movement in movements) {
    add(movement.toAccountId, movement.amount);
    add(movement.fromAccountId, -movement.amount);
  }
  for (final debt in debts) {
    for (final entry in debt.entries) {
      add(entry.accountId, debt.accountEffectOf(entry));
    }
  }

  final sorted = accounts.toList()
    ..sort((a, b) {
      if (a.isArchived != b.isArchived) {
        return a.isArchived ? 1 : -1;
      }
      final order = a.sortOrder.compareTo(b.sortOrder);
      return order != 0 ? order : a.createdAt.compareTo(b.createdAt);
    });

  var available = Money.zero;
  var cardDebt = Money.zero;
  final balances = <AccountBalance>[];
  for (final account in sorted) {
    final balance =
        account.openingBalance + Money.minor(deltas[account.id] ?? 0);
    balances.add(AccountBalance(account: account, balance: balance));
    if (account.isArchived) {
      continue;
    }
    if (account.kind.isLiability) {
      if (balance.isNegative) {
        cardDebt += -balance;
      }
    } else if (account.includeInTotal) {
      available += balance;
    }
  }
  return AccountsOverview(
    balances: List.unmodifiable(balances),
    available: available,
    creditCardDebt: cardDebt,
  );
}
