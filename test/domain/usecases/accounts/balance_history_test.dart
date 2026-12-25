import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/account_movement.dart';
import 'package:masrofy/domain/entities/debt.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/accounts/account_balances.dart';
import 'package:masrofy/domain/usecases/accounts/balance_history.dart';
import 'package:masrofy/domain/value_objects/money.dart';

final _now = DateTime(2026, 12, 25);

Account _account(
  String id, {
  AccountKind kind = AccountKind.cash,
  num opening = 0,
  bool archived = false,
  bool included = true,
}) => Account(
  id: id,
  name: id,
  kind: kind,
  openingBalance: Money.fromMajor(opening),
  colorValue: 0,
  iconKey: 'cash',
  isArchived: archived,
  includeInTotal: included,
  createdAt: _now,
  updatedAt: _now,
);

FinancialTransaction _spend(String account, num amount, DateTime date) =>
    FinancialTransaction(
      id: '$account$amount$date',
      type: TransactionType.expense,
      amount: Money.fromMajor(amount),
      categoryId: 'c',
      accountId: account,
      date: date,
      createdAt: date,
      updatedAt: date,
    );

void main() {
  test('follows the balance month by month and ends at today', () {
    final accounts = [_account('cash', opening: 1000), _account('bank')];
    final transactions = [
      _spend('cash', 100, DateTime(2026, 10, 5)),
      _spend('cash', 50, DateTime(2026, 12, 5)),
    ];
    final movements = [
      // A transfer moves money without changing the total.
      AccountMovement(
        id: 'm',
        kind: MovementKind.transfer,
        amount: Money.fromMajor(300),
        fromAccountId: 'cash',
        toAccountId: 'bank',
        date: DateTime(2026, 11, 2),
        createdAt: _now,
        updatedAt: _now,
      ),
    ];
    final points = buildBalanceHistory(
      accounts: accounts,
      transactions: transactions,
      movements: movements,
      now: _now,
    );
    expect(points.map((p) => p.month), [
      DateTime(2026, 10),
      DateTime(2026, 11),
      DateTime(2026, 12),
    ]);
    expect(points.map((p) => p.net), [
      Money.fromMajor(900),
      Money.fromMajor(900),
      Money.fromMajor(850),
    ]);
  });

  test('the last point equals the figure on the accounts page', () {
    final accounts = [
      _account('cash', opening: 500),
      _account('card', kind: AccountKind.creditCard),
      _account('paid-card', kind: AccountKind.creditCard, opening: 40),
      _account('hidden', opening: 900, included: false),
      _account('old', opening: 70, archived: true),
    ];
    final transactions = [
      _spend('card', 200, DateTime(2026, 3)),
      _spend('hidden', 10, DateTime(2026, 4)),
      _spend('old', 10, DateTime(2026, 4)),
      // Entered for a coming day: today's balance has it already.
      _spend('cash', 30, DateTime(2027, 1, 3)),
    ];
    final debts = [
      Debt(
        id: 'd',
        personName: 'Ali',
        direction: DebtDirection.owedToMe,
        entries: [
          DebtEntry(
            id: 'e',
            kind: DebtEntryKind.principal,
            amount: Money.fromMajor(100),
            date: DateTime(2026, 6),
            accountId: 'cash',
          ),
        ],
        createdAt: _now,
        updatedAt: _now,
      ),
    ];
    final points = buildBalanceHistory(
      accounts: accounts,
      transactions: transactions,
      debts: debts,
      now: _now,
    );
    expect(points.first.month, DateTime(2026, 3));
    expect(points.first.net, Money.fromMajor(300));
    expect(
      points.last.net,
      buildAccountsOverview(
        accounts: accounts,
        transactions: transactions,
        debts: debts,
      ).netPosition,
    );
  });

  test('keeps a year; older activity is in its first month', () {
    final points = buildBalanceHistory(
      accounts: [_account('cash', opening: 1000)],
      transactions: [
        _spend('cash', 100, DateTime(2024, 5)),
        _spend('cash', 100, DateTime(2026, 2)),
      ],
      now: _now,
    );
    expect(points, hasLength(balanceHistoryMonths));
    expect(points.first.month, DateTime(2026));
    expect(points.first.net, Money.fromMajor(900));
    expect(points[1].net, Money.fromMajor(800));
  });

  test('has nothing to draw without accounts or activity', () {
    expect(
      buildBalanceHistory(accounts: const [], transactions: [], now: _now),
      isEmpty,
    );
    expect(
      buildBalanceHistory(
        accounts: [_account('cash', opening: 10)],
        transactions: const [],
        now: _now,
      ),
      isEmpty,
    );
  });
}
