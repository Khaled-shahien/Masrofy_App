import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/recurring_payment.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/accounts/account_balances.dart';
import 'package:masrofy/domain/usecases/outlook/spending_outlook.dart';
import 'package:masrofy/domain/usecases/recurring/recurrence_schedule.dart';
import 'package:masrofy/domain/value_objects/money.dart';

void main() {
  // 21 December: 11 days left in the month, today included.
  final now = DateTime(2026, 12, 21, 15, 30);

  Account account(
    String id, {
    AccountKind kind = AccountKind.cash,
    int opening = 0,
    bool includeInTotal = true,
    bool archived = false,
  }) => Account(
    id: id,
    name: id,
    kind: kind,
    openingBalance: Money.fromMajor(opening.toDouble()),
    colorValue: 0,
    iconKey: 'payments',
    includeInTotal: includeInTotal,
    isArchived: archived,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  RecurringPayment rule(
    String id,
    int amount,
    DateTime start, {
    TransactionType type = TransactionType.expense,
    bool paused = false,
    List<DateTime> skipped = const [],
  }) => RecurringPayment(
    id: id,
    title: id,
    type: type,
    amount: Money.fromMajor(amount.toDouble()),
    categoryId: 'c',
    frequency: RecurrenceFrequency.monthly,
    startDate: start,
    isPaused: paused,
    skippedDates: skipped,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  FinancialTransaction spend(
    String id,
    int amount,
    DateTime date, {
    String? accountId = 'cash',
    String? recurringId,
    bool refund = false,
  }) => FinancialTransaction(
    id: id,
    type: TransactionType.expense,
    amount: Money.fromMajor(amount.toDouble()),
    categoryId: 'c',
    date: date,
    accountId: accountId,
    recurringId: recurringId,
    isRefund: refund,
    createdAt: date,
    updatedAt: date,
  );

  SpendingOutlook? outlook({
    required List<Account> accounts,
    List<RecurringPayment> rules = const [],
    List<FinancialTransaction> transactions = const [],
    DateTime? at,
  }) => buildSpendingOutlook(
    overview: buildAccountsOverview(
      accounts: accounts,
      transactions: transactions,
    ),
    rules: rules,
    transactions: transactions,
    now: at ?? now,
  );

  Money egp(num value) => Money.fromMajor(value.toDouble());

  test('shares the money left after bills over the days of the month', () {
    final result = outlook(
      accounts: [account('cash', opening: 3000)],
      rules: [rule('rent', 800, DateTime(2026, 12, 28))],
    )!;

    expect(result.spendable, egp(3000));
    expect(result.committed, egp(800));
    expect(result.free, egp(2200));
    expect(result.lastDay, DateTime(2026, 12, 31));
    expect(result.daysLeft, 11);
    expect(result.nextIncome, isNull);
    expect(result.dayLimit, egp(200));
    expect(result.leftToday, egp(200));
  });

  test('counts only everyday accounts', () {
    final result = outlook(
      accounts: [
        account('cash', opening: 1100),
        account('savings', kind: AccountKind.savings, opening: 9000),
        account('card', kind: AccountKind.creditCard, opening: -500),
        account('hidden', opening: 700, includeInTotal: false),
        account('old', opening: 700, archived: true),
      ],
    )!;
    expect(result.spendable, egp(1100));

    expect(
      outlook(accounts: [account('s', kind: AccountKind.savings)]),
      isNull,
    );
  });

  test('ends the day before the next income and ignores later bills', () {
    final result = outlook(
      accounts: [account('cash', opening: 1000)],
      rules: [
        rule(
          'salary',
          8000,
          DateTime(2026, 12, 25),
          type: TransactionType.income,
        ),
        rule('net', 200, DateTime(2026, 12, 23)),
        rule('rent', 5000, DateTime(2026, 12, 28)),
      ],
    )!;
    expect(result.nextIncome?.id, 'salary');
    expect(result.lastDay, DateTime(2026, 12, 24));
    expect(result.daysLeft, 4);
    expect(result.committed, egp(200));
    expect(result.dayLimit, egp(200));
    // The time line still shows what comes after.
    expect(result.events.map((e) => (e.rule.id, e.balanceAfter)), [
      ('net', egp(800)),
      ('salary', egp(8800)),
      ('rent', egp(3800)),
    ]);
  });

  test('an income due today does not end the period today', () {
    final result = outlook(
      accounts: [account('cash', opening: 1100)],
      rules: [
        rule(
          'salary',
          500,
          DateTime(2026, 1, 21),
          type: TransactionType.income,
        ),
      ],
    )!;
    // The next one, 21 January, is past the 30 days looked at.
    expect(result.lastDay.isBefore(now), isFalse);
    expect(result.daysLeft, greaterThan(1));
  });

  test('todays limit does not shrink while it is spent', () {
    final accounts = [account('cash', opening: 2200)];
    final morning = outlook(accounts: accounts)!;
    final evening = outlook(
      accounts: accounts,
      transactions: [spend('t', 150, DateTime(2026, 12, 21))],
    )!;
    expect(morning.dayLimit, egp(200));
    expect(evening.dayLimit, egp(200));
    expect(evening.leftToday, egp(50));
    expect(evening.usedToday, closeTo(0.75, 0.001));
  });

  test('spending without an account changes no limit', () {
    final result = outlook(
      accounts: [account('cash', opening: 2200)],
      transactions: [
        spend('t', 150, DateTime(2026, 12, 21), accountId: null),
      ],
    )!;
    expect(result.dayLimit, egp(200));
    expect(result.spentToday, Money.zero);
  });

  test('paying a bill moves it out of the committed money only', () {
    final accounts = [account('cash', opening: 3000)];
    final rent = rule('rent', 800, DateTime(2026, 1, 21));
    final before = outlook(accounts: accounts, rules: [rent])!;
    final after = outlook(
      accounts: accounts,
      rules: [rent],
      transactions: [
        spend(
          RecurrenceSchedule.transactionIdFor('rent', DateTime(2026, 11, 21)),
          0,
          DateTime(2026, 11, 21),
          recurringId: 'rent',
        ),
        spend(
          RecurrenceSchedule.transactionIdFor('rent', DateTime(2026, 12, 21)),
          800,
          DateTime(2026, 12, 21),
          recurringId: 'rent',
        ),
      ],
    )!;
    // November's payment was missing before, so it counted as overdue.
    expect(before.committed, egp(1600));
    expect(after.committed, Money.zero);
    expect(after.free, egp(2200));
    expect(after.spentToday, Money.zero);
  });

  test('paused, skipped and long forgotten bills are left out', () {
    final result = outlook(
      accounts: [account('cash', opening: 1000)],
      rules: [
        rule('paused', 100, DateTime(2026, 12, 25), paused: true),
        rule(
          'skipped',
          100,
          DateTime(2026, 12, 26),
          skipped: [DateTime(2026, 12, 26)],
        ),
        // Unpaid since January: only the last month still counts.
        rule('forgotten', 100, DateTime(2026, 1, 15)),
      ],
    )!;
    expect(result.committed, egp(100));
    expect(result.events.first.isOverdue, isTrue);
  });

  test('says when bills need more than there is', () {
    final result = outlook(
      accounts: [account('cash', opening: 500)],
      rules: [rule('rent', 800, DateTime(2026, 1, 28))],
    )!;
    expect(result.isShort, isTrue);
    expect(result.dayLimit, Money.zero);
    expect(result.firstShortage?.rule.id, 'rent');
  });

  test('the last day of the month still has one day', () {
    final result = outlook(
      accounts: [account('cash', opening: 300)],
      at: DateTime(2026, 12, 31, 23, 59),
    )!;
    expect(result.daysLeft, 1);
    expect(result.dayLimit, egp(300));
  });

  test('estimates the end of the period from usual spending', () {
    final transactions = [
      for (var day = 1; day <= 10; day++)
        spend('t$day', 50, DateTime(2026, 12, 21 - day, 12)),
    ];
    final result = outlook(
      accounts: [account('cash', opening: 2700)],
      transactions: transactions,
    )!;
    expect(result.spendable, egp(2200));
    expect(result.usualPerDay, egp(50));
    // 11 days of 50, today included because nothing was spent yet.
    expect(result.expectedAtEnd, egp(2200 - 550));
  });

  test('gives no estimate with less than a week of records', () {
    final result = outlook(
      accounts: [account('cash', opening: 1000)],
      transactions: [spend('t', 50, DateTime(2026, 12, 18))],
    )!;
    expect(result.usualPerDay, isNull);
    expect(result.expectedAtEnd, isNull);
  });

  test('day counts survive the change to summer time', () {
    // Egypt moves the clock on the last Friday of April.
    final result = outlook(
      accounts: [account('cash', opening: 700)],
      at: DateTime(2026, 4, 24, 1),
    )!;
    expect(result.daysLeft, 7);
    expect(result.dayLimit, egp(100));
  });
}
