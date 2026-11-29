import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/account_movement.dart';
import 'package:masrofy/domain/entities/debt.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/report_filter.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/accounts/account_balances.dart';
import 'package:masrofy/domain/usecases/dashboard/build_dashboard_summary.dart';
import 'package:masrofy/domain/usecases/reports/build_report.dart';
import 'package:masrofy/domain/value_objects/money.dart';

final _date = DateTime(2026, 11, 10);

Account _account(
  String id, {
  AccountKind kind = AccountKind.cash,
  int opening = 0,
  int? limit,
  bool archived = false,
  bool included = true,
  int order = 0,
}) => Account(
  id: id,
  name: id,
  kind: kind,
  openingBalance: Money.fromMajor(opening),
  creditLimit: limit == null ? null : Money.fromMajor(limit),
  colorValue: 0,
  iconKey: 'payments',
  isArchived: archived,
  includeInTotal: included,
  sortOrder: order,
  createdAt: _date,
  updatedAt: _date,
);

FinancialTransaction _tx(
  String id,
  TransactionType type,
  int amount, {
  String? accountId,
}) => FinancialTransaction(
  id: id,
  type: type,
  amount: Money.fromMajor(amount),
  categoryId: 'c',
  date: _date,
  accountId: accountId,
  createdAt: _date,
  updatedAt: _date,
);

AccountMovement _move(
  String id,
  MovementKind kind,
  int amount, {
  String? from,
  String? to,
}) => AccountMovement(
  id: id,
  kind: kind,
  amount: Money.fromMajor(amount),
  fromAccountId: from,
  toAccountId: to,
  date: _date,
  createdAt: _date,
  updatedAt: _date,
);

void main() {
  test('balance = opening + income - expense + movements + debts', () {
    final overview = buildAccountsOverview(
      accounts: [
        _account('cash', opening: 1000),
        _account('vf', kind: AccountKind.mobileWallet, order: 1),
      ],
      transactions: [
        _tx('1', TransactionType.expense, 200, accountId: 'cash'),
        _tx('2', TransactionType.income, 50, accountId: 'vf'),
        _tx('3', TransactionType.expense, 999), // unassigned: no account
      ],
      movements: [
        _move('t', MovementKind.transfer, 300, from: 'cash', to: 'vf'),
        _move('a', MovementKind.adjustment, 25, to: 'cash'),
      ],
      debts: [
        Debt(
          id: 'd',
          personName: 'Mona',
          direction: DebtDirection.owedToMe,
          entries: [
            DebtEntry(
              id: 'p',
              kind: DebtEntryKind.principal,
              amount: Money.fromMajor(100),
              date: _date,
              accountId: 'cash',
            ),
            DebtEntry(
              id: 'r',
              kind: DebtEntryKind.repayment,
              amount: Money.fromMajor(40),
              date: _date,
              accountId: 'vf',
            ),
          ],
          createdAt: _date,
          updatedAt: _date,
        ),
      ],
    );

    expect(overview.byId('cash')!.balance, Money.fromMajor(425));
    expect(overview.byId('vf')!.balance, Money.fromMajor(390));
    expect(overview.available, Money.fromMajor(815));
  });

  test('credit card debt is never counted as available money', () {
    final overview = buildAccountsOverview(
      accounts: [
        _account('cash', opening: 500),
        _account('card', kind: AccountKind.creditCard, limit: 10000),
        _account('old', opening: 70, archived: true),
        _account('hidden', opening: 30, included: false),
      ],
      transactions: [
        _tx('1', TransactionType.expense, 2500, accountId: 'card'),
      ],
    );

    expect(overview.available, Money.fromMajor(500));
    expect(overview.creditCardDebt, Money.fromMajor(2500));
    expect(overview.netPosition, Money.fromMajor(-2000));
    expect(overview.byId('card')!.availableCredit, Money.fromMajor(7500));
    expect(overview.active.map((b) => b.account.id), [
      'cash',
      'card',
      'hidden',
    ]);
    expect(overview.balances.last.account.id, 'old');
  });

  test('transfers and adjustments never reach reports or the dashboard', () {
    // Reports and dashboard read transactions only; movements are a
    // separate entity, so moving money cannot inflate income or spending.
    final transactions = [
      _tx('1', TransactionType.expense, 100, accountId: 'cash'),
    ];
    final summary = BuildDashboardSummary(now: () => _date)(transactions);
    expect(summary.today.expense, Money.fromMajor(100));
    expect(summary.today.income, Money.zero);

    final report = BuildReport(now: () => _date)(
      transactions: transactions,
      filter: const ReportFilter(),
    );
    expect(report.summary.totalIncome, Money.zero);
  });

  group('AccountMovement', () {
    test('validates its shape', () {
      expect(
        _move('t', MovementKind.transfer, 1, from: 'a', to: 'b').isWellFormed,
        isTrue,
      );
      expect(
        _move('t', MovementKind.transfer, 1, from: 'a', to: 'a').isWellFormed,
        isFalse,
      );
      expect(
        _move('t', MovementKind.transfer, 1, from: 'a').isWellFormed,
        isFalse,
      );
      expect(
        _move('a', MovementKind.adjustment, 1, to: 'a').isWellFormed,
        isTrue,
      );
      expect(
        _move('a', MovementKind.adjustment, 1, from: 'a', to: 'b').isWellFormed,
        isFalse,
      );
      expect(
        _move('a', MovementKind.adjustment, 0, to: 'a').isWellFormed,
        isFalse,
      );
    });
  });
}
