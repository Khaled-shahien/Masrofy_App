import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/datasources/record_store/hive_record_store.dart';
import 'package:masrofy/data/models/feature_record_codecs.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/debt.dart';
import 'package:masrofy/domain/entities/recurring_payment.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/accounts/account_balances.dart';
import 'package:masrofy/domain/usecases/calendar/month_calendar.dart';
import 'package:masrofy/domain/usecases/debts/circle_schedule.dart';
import 'package:masrofy/domain/usecases/debts/debt_service.dart';
import 'package:masrofy/domain/usecases/outlook/spending_outlook.dart';
import 'package:masrofy/domain/usecases/plan/plan_validation.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/presentation/cubits/plan/debts_cubit.dart';

final _now = DateTime(2026, 12, 25);

final _cash = Account(
  id: 'cash',
  name: 'Cash',
  kind: AccountKind.cash,
  openingBalance: Money.fromMajor(5000),
  colorValue: 0,
  iconKey: 'cash',
  createdAt: _now,
  updatedAt: _now,
);

/// 5 people, 1,000 each month from 31 October, the user collects third.
MoneyCircle _terms({int turns = 5, int mine = 3, num amount = 1000}) =>
    MoneyCircle(
      installment: Money.fromMajor(amount),
      turnCount: turns,
      myTurn: mine,
      startDate: DateTime(2026, 10, 31),
    );

void main() {
  late InMemoryRecordStore<Debt> debts;
  late DebtService service;

  setUp(() {
    var id = 0;
    debts = InMemoryRecordStore((debt) => debt.id);
    service = DebtService(
      debts: debts,
      accounts: InMemoryRecordStore((a) => a.id, [_cash]),
      generateId: () => 'id${id++}',
      now: () => _now,
    );
  });

  Future<Debt> only() async => (await debts.getAll()).single;
  Future<void> pay(Debt circle) => service.addCircleEntry(
    debtId: circle.id,
    kind: DebtEntryKind.principal,
    date: _now,
    accountId: 'cash',
  );
  Future<void> collect(Debt circle) => service.addCircleEntry(
    debtId: circle.id,
    kind: DebtEntryKind.repayment,
    date: _now,
    accountId: 'cash',
  );
  Future<Money> cash() async => buildAccountsOverview(
    accounts: [_cash],
    transactions: const [],
    debts: await debts.getAll(),
  ).available;

  test('from first payment to the end: balance, sides and finish', () async {
    final circle = await service.createCircle(
      name: ' Family ',
      circle: _terms(),
    );
    expect(circle.personName, 'Family');
    expect(circle.net, Money.zero);
    expect(circle.isSettled, isFalse);
    expect(await cash(), Money.fromMajor(5000));

    await pay(circle);
    await pay(circle);
    // The circle holds the user's money: an asset, not an expense.
    expect((await only()).net, Money.fromMajor(2000));
    expect(await cash(), Money.fromMajor(3000));

    await collect(circle);
    // Collected 5,000 after paying 2,000: 3,000 still has to be paid.
    expect((await only()).net, Money.fromMajor(-3000));
    expect(await cash(), Money.fromMajor(8000));

    await pay(circle);
    await pay(circle);
    expect((await only()).isSettled, isFalse);
    await pay(circle);
    final finished = await only();
    expect(finished.net, Money.zero);
    expect(finished.isSettled, isTrue);
    expect(await cash(), Money.fromMajor(5000));
  });

  test('cannot pay or collect more often than agreed', () async {
    final circle = await service.createCircle(
      name: 'Work',
      circle: _terms(),
      turnsPaid: 5,
    );
    final tooMany = throwsA(
      isA<PlanValidationException>().having(
        (e) => e.reason,
        'reason',
        PlanFailureReason.amountTooHigh,
      ),
    );
    await expectLater(pay(circle), tooMany);
    await expectLater(collect(circle), tooMany);
    // Free amounts belong to ordinary debts.
    await expectLater(
      service.addEntry(
        debtId: circle.id,
        kind: DebtEntryKind.principal,
        amount: Money.fromMajor(5),
        date: _now,
      ),
      throwsA(isA<PlanValidationException>()),
    );
  });

  test('a running circle joins without moving balances', () async {
    final circle = await service.createCircle(
      name: 'Neighbours',
      circle: _terms(),
      turnsPaid: 3,
    );
    // Turn 3 was the user's, so the pot was collected as well.
    expect(circle.isPayoutReceived, isTrue);
    expect(circle.net, Money.fromMajor(-2000));
    expect(await cash(), Money.fromMajor(5000));
    // The third turn is due on 31 December and was paid early.
    expect(circle.entries.map((entry) => entry.date), [
      DateTime(2026, 10, 31),
      DateTime(2026, 11, 30),
      _now,
      _now,
    ]);
  });

  test('a running circle started as many turns ago as were paid', () {
    DateTime start(int paid, RecurrenceFrequency frequency) => circleStartDate(
      next: _now,
      turnsPaid: paid,
      frequency: frequency,
    );
    expect(start(0, RecurrenceFrequency.monthly), _now);
    expect(start(4, RecurrenceFrequency.monthly), DateTime(2026, 8, 25));
    expect(start(14, RecurrenceFrequency.monthly), DateTime(2025, 10, 25));
    expect(start(2, RecurrenceFrequency.weekly), DateTime(2026, 12, 11));
  });

  test('deleting an entry corrects a mistake, even the only one', () async {
    final circle = await service.createCircle(name: 'A', circle: _terms());
    await pay(circle);
    await collect(circle);
    final entries = (await only()).entries;
    await service.deleteEntry(debtId: circle.id, entryId: entries.first.id);
    await service.deleteEntry(debtId: circle.id, entryId: entries.last.id);
    expect((await only()).entries, isEmpty);
    expect(await cash(), Money.fromMajor(5000));
  });

  test('rejects impossible terms', () async {
    for (final (terms, paid) in [
      (_terms(turns: 1, mine: 1), 0),
      (_terms(turns: 61), 0),
      (_terms(mine: 6), 0),
      (_terms(mine: 0), 0),
      (_terms(), 6),
      (_terms(), -1),
    ]) {
      await expectLater(
        service.createCircle(name: 'x', circle: terms, turnsPaid: paid),
        throwsA(isA<PlanValidationException>()),
      );
    }
    expect(await debts.getAll(), isEmpty);
  });

  test('swapping turns moves the day the pot is expected', () async {
    final circle = await service.createCircle(name: 'A', circle: _terms());
    await service.updateCircle(debtId: circle.id, name: 'B', myTurn: 5);
    final payout = circleRules([await only()]).last;
    expect(payout.type, TransactionType.income);
    expect(payout.startDate, DateTime(2027, 2, 28));
  });

  test('due dates keep the day of the month', () {
    expect(
      [for (var turn = 1; turn <= 5; turn++) circleTurnDate(_terms(), turn)],
      [
        DateTime(2026, 10, 31),
        DateTime(2026, 11, 30),
        DateTime(2026, 12, 31),
        DateTime(2027, 1, 31),
        DateTime(2027, 2, 28),
      ],
    );
    final weekly = MoneyCircle(
      installment: Money.fromMajor(1),
      turnCount: 3,
      myTurn: 1,
      startDate: DateTime(2026, 12, 25),
      frequency: RecurrenceFrequency.weekly,
    );
    expect(circleTurnDate(weekly, 3), DateTime(2027, 1, 8));
  });

  test('the outlook sets the next turn aside and sees the pot', () async {
    final circle = await service.createCircle(
      name: 'A',
      circle: _terms(mine: 4),
      turnsPaid: 2,
    );
    final outlook = buildSpendingOutlook(
      overview: buildAccountsOverview(
        accounts: [_cash],
        transactions: const [],
        debts: [circle],
      ),
      rules: circleRules([circle]),
      transactions: const [],
      now: _now,
    )!;
    // Turn 3 on 31 December; turn 4 is outside the 30 days.
    expect(outlook.committed, Money.fromMajor(1000));
    expect(outlook.events.single.dueDate, DateTime(2026, 12, 31));
  });

  test('the calendar shows paid and open turns', () async {
    final circle = await service.createCircle(
      name: 'A',
      circle: _terms(),
      turnsPaid: 1,
    );
    CalendarDueState stateOf(DateTime month, DateTime day) =>
        buildMonthCalendar(
          month: month,
          transactions: const [],
          rules: circleRules([circle]),
          today: _now,
        ).dayOf(day)!.bills.first.state;
    expect(
      stateOf(DateTime(2026, 10), DateTime(2026, 10, 31)),
      CalendarDueState.paid,
    );
    expect(
      stateOf(DateTime(2026, 11), DateTime(2026, 11, 30)),
      CalendarDueState.overdue,
    );
    expect(
      stateOf(DateTime(2026, 12), DateTime(2026, 12, 31)),
      CalendarDueState.due,
    );
  });

  test('a finished circle leaves nothing on the schedule', () async {
    final circle = await service.createCircle(
      name: 'A',
      circle: _terms(),
      turnsPaid: 5,
    );
    expect(circleRules([circle]), isEmpty);
  });

  test('debt totals put a circle on the side it is on', () async {
    final before = await service.createCircle(
      name: 'A',
      circle: _terms(mine: 5),
      turnsPaid: 2,
    );
    final after = await service.createCircle(
      name: 'B',
      circle: _terms(mine: 1),
      turnsPaid: 1,
    );
    final state = DebtsState(debts: [before, after]);
    expect(state.owedToMe, Money.fromMajor(2000));
    expect(state.iOwe, Money.fromMajor(4000));
  });

  group('storage', () {
    test('keeps every term', () async {
      final circle = await service.createCircle(
        name: 'A',
        circle: _terms(),
        turnsPaid: 3,
      );
      expect(debtFromJson(debtToJson(circle)), circle);
    });

    test('a debt from an older version has no circle', () async {
      await service.createDebt(
        personName: 'Ali',
        direction: DebtDirection.iOwe,
        amount: Money.fromMajor(10),
        date: _now,
      );
      final json = debtToJson(await only());
      expect(json, isNot(contains('circle')));
      expect(debtFromJson(json).circle, isNull);
    });

    test('refuses damaged terms instead of guessing', () async {
      final json = debtToJson(
        await service.createCircle(name: 'A', circle: _terms()),
      );
      for (final damaged in [
        {...json['circle'] as Map<String, dynamic>, 'myTurn': 9},
        {...json['circle'] as Map<String, dynamic>, 'turnCount': '5'},
        {...json['circle'] as Map<String, dynamic>, 'installmentMinor': 0},
        'five people',
      ]) {
        expect(
          () => debtFromJson({...json, 'circle': damaged}),
          throwsFormatException,
        );
      }
    });
  });
}
