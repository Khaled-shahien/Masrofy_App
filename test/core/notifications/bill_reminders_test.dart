import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/notifications/bill_reminder_planner.dart';
import 'package:masrofy/core/notifications/bill_reminder_sync.dart';
import 'package:masrofy/core/notifications/reminder_settings_store.dart';
import 'package:masrofy/domain/entities/debt.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/recurring_payment.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/debts/circle_schedule.dart';
import 'package:masrofy/domain/usecases/recurring/recurrence_schedule.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/presentation/notifications/bill_reminder_text.dart';

import '../../support/fake_notification_gateway.dart';

final _now = DateTime(2026, 11, 29, 12);

RecurringPayment _rule({
  String id = 'rent',
  String title = 'Rent',
  DateTime? start,
  bool paused = false,
  int? limit,
  RecurrenceFrequency frequency = RecurrenceFrequency.monthly,
}) => RecurringPayment(
  id: id,
  title: title,
  type: TransactionType.expense,
  amount: Money.fromMajor(4500),
  categoryId: 'c',
  frequency: frequency,
  startDate: start ?? DateTime(2026, 12, 5),
  occurrenceLimit: limit,
  isPaused: paused,
  createdAt: _now,
  updatedAt: _now,
);

FinancialTransaction _paid(String ruleId, DateTime due) => FinancialTransaction(
  id: RecurrenceSchedule.transactionIdFor(ruleId, due),
  type: TransactionType.expense,
  amount: Money.fromMajor(1),
  categoryId: 'c',
  date: due,
  recurringId: ruleId,
  createdAt: due,
  updatedAt: due,
);

const _on = BillReminderSettings(enabled: true);

void main() {
  group('BillReminderPlanner', () {
    test('plans the next three open occurrences at the chosen hour', () {
      final plan = BillReminderPlanner.plan(
        rules: [_rule()],
        transactionIds: {
          RecurrenceSchedule.transactionIdFor('rent', DateTime(2026, 12, 5)),
        },
        settings: _on,
        now: _now,
      );
      expect(plan.map((r) => r.dueDate), [
        DateTime(2027, 1, 5),
        DateTime(2027, 2, 5),
        DateTime(2027, 3, 5),
      ]);
      // One day before, at 10:00 local wall-clock time.
      expect(plan.first.fireAt, DateTime(2027, 1, 4, 10));
    });

    test('skips paused, disabled and past reminders', () {
      expect(
        BillReminderPlanner.plan(
          rules: [_rule(paused: true)],
          transactionIds: const {},
          settings: _on,
          now: _now,
        ),
        isEmpty,
      );
      expect(
        BillReminderPlanner.plan(
          rules: [_rule()],
          transactionIds: const {},
          settings: const BillReminderSettings(),
          now: _now,
        ),
        isEmpty,
      );
      // Due today at 10:00 with "same day": already past at 12:00.
      final today = BillReminderPlanner.plan(
        rules: [_rule(start: DateTime(2026, 11, 29), limit: 1)],
        transactionIds: const {},
        settings: _on.copyWith(daysBefore: 0),
        now: _now,
      );
      expect(today, isEmpty);
    });

    test('keeps the reminder hour across Egypt DST (wall clock)', () {
      final plan = BillReminderPlanner.plan(
        rules: [
          _rule(
            start: DateTime(2027, 4, 23),
            frequency: RecurrenceFrequency.weekly,
          ),
        ],
        transactionIds: const {},
        settings: _on.copyWith(daysBefore: 0, hour: 8),
        now: DateTime(2027, 4, 20),
      );
      expect(plan.map((r) => r.fireAt.hour).toSet(), {8});
    });

    test('budgets to the nearest 50 reminders, ascending', () {
      final rules = [
        for (var i = 0; i < 30; i++)
          _rule(id: 'r$i', start: DateTime(2026, 12, 1 + i)),
      ];
      final plan = BillReminderPlanner.plan(
        rules: rules,
        transactionIds: const {},
        settings: _on,
        now: _now,
      );
      expect(plan, hasLength(BillReminderPlanner.budget));
      for (var i = 1; i < plan.length; i++) {
        expect(plan[i].fireAt.isBefore(plan[i - 1].fireAt), isFalse);
      }
    });

    test('IDs are stable for the same input and change on edits', () {
      final reminder = BillReminderPlanner.plan(
        rules: [_rule()],
        transactionIds: const {},
        settings: _on,
        now: _now,
      ).first;
      final id = BillReminderPlanner.notificationId(reminder, 'a');
      expect(BillReminderPlanner.notificationId(reminder, 'a'), id);
      expect(BillReminderPlanner.notificationId(reminder, 'b'), isNot(id));
      final moved = PlannedBillReminder(
        rule: reminder.rule,
        dueDate: reminder.dueDate,
        fireAt: reminder.fireAt.add(const Duration(hours: 2)),
      );
      expect(BillReminderPlanner.notificationId(moved, 'a'), isNot(id));
      expect(id, inInclusiveRange(0, 0x7FFFFFFF));
    });
  });

  group('BillReminderSync', () {
    late FakeNotificationGateway gateway;
    late InMemoryReminderSettingsStore settings;
    late List<RecurringPayment> rules;
    late List<FinancialTransaction> transactions;
    var hideNames = false;

    BillReminderSync build() => BillReminderSync(
      gateway: gateway,
      settings: settings,
      rules: () async => rules,
      transactions: () async => transactions,
      hideNames: () async => hideNames,
      text: (reminder, {required showName}) =>
          billReminderText('en', reminder, showName: showName),
      dailyText: () => dailyReminderText('en'),
      now: () => _now,
    );

    setUp(() {
      gateway = FakeNotificationGateway();
      settings = InMemoryReminderSettingsStore(_on);
      rules = [_rule()];
      transactions = [];
      hideNames = false;
    });

    test('schedules once and is a no-op when nothing changed', () async {
      final sync = build();
      await sync.sync();
      expect(gateway.pending, hasLength(3));
      gateway.calls.clear();

      await sync.sync();
      expect(gateway.calls, isEmpty);
    });

    test('paying a bill replaces its reminder with the next one', () async {
      final sync = build();
      await sync.sync();
      final before = gateway.pending.values.map((n) => n.fireAt).toList()
        ..sort();
      expect(before.first, DateTime(2026, 12, 4, 10));

      transactions = [_paid('rent', DateTime(2026, 12, 5))];
      await sync.sync();
      final after = gateway.pending.values.map((n) => n.fireAt).toList()
        ..sort();
      expect(after.first, DateTime(2027, 1, 4, 10));
      expect(after, hasLength(3));
    });

    test('changing the hour reschedules; disabling cancels all', () async {
      final sync = build();
      await sync.sync();
      final oldIds = gateway.pending.keys.toSet();

      await settings.saveBillReminders(_on.copyWith(hour: 20));
      await sync.sync();
      expect(gateway.pending.keys.toSet().intersection(oldIds), isEmpty);
      expect(gateway.pending.values.every((n) => n.fireAt.hour == 20), isTrue);

      await settings.saveBillReminders(_on.copyWith(enabled: false));
      await sync.sync();
      expect(gateway.pending, isEmpty);
    });

    test('never shows amounts; hides names under app lock', () async {
      await build().sync();
      final shown = gateway.pending.values.first;
      expect(shown.body, contains('Rent'));
      expect(shown.body, isNot(contains('4')));
      expect(shown.payload, BillReminderSync.billsPayload);

      hideNames = true;
      await build().sync();
      expect(
        gateway.pending.values.any((n) => n.body.contains('Rent')),
        isFalse,
      );
    });

    test('restored data reconciles to exactly the desired set', () async {
      gateway.pending[123] = (await build().desiredNotifications()).first;
      await build().sync();
      expect(gateway.pending.containsKey(123), isFalse);
      expect(gateway.pending, hasLength(3));
    });
  });

  test('Arabic text uses the right day wording and no amount', () {
    final reminder = PlannedBillReminder(
      rule: _rule(title: 'النت'),
      dueDate: DateTime(2026, 12, 5),
      fireAt: DateTime(2026, 12, 4, 10),
    );
    final text = billReminderText('ar', reminder, showName: true);
    expect(text.title, 'تذكير بفاتورة');
    expect(text.body, 'النت: الميعاد بكرة');
    expect(
      billReminderText('ar', reminder, showName: false).body,
      'عندك دفعة مستحقة بكرة',
    );
  });

  group('money circles', () {
    final circle = Debt(
      id: 'c1',
      personName: 'Family',
      direction: DebtDirection.owedToMe,
      circle: MoneyCircle(
        installment: Money.fromMajor(1000),
        turnCount: 3,
        myTurn: 2,
        startDate: DateTime(2026, 12, 5),
      ),
      entries: const [],
      createdAt: _now,
      updatedAt: _now,
    );

    test('turns and the pot are reminded about, and open the debts', () async {
      final gateway = FakeNotificationGateway();
      await BillReminderSync(
        gateway: gateway,
        settings: InMemoryReminderSettingsStore(_on),
        rules: () async => [
          _rule(),
          ...circleRules([circle]),
        ],
        transactions: () async => const [],
        hideNames: () async => false,
        text: (reminder, {required showName}) =>
            billReminderText('en', reminder, showName: showName),
        dailyText: () => dailyReminderText('en'),
        now: () => _now,
      ).sync();
      Iterable<String> bodies(String payload) => gateway.pending.values
          .where((n) => n.payload == payload)
          .map((n) => n.body);
      expect(bodies(BillReminderSync.circlesPayload), hasLength(4));
      expect(
        bodies(BillReminderSync.circlesPayload),
        containsAll(<String>[
          'Family is due tomorrow',
          'Family: you collect tomorrow',
        ]),
      );
      expect(bodies(BillReminderSync.billsPayload), hasLength(3));
    });

    test('a hidden name stays hidden', () {
      final payout = circleRules([circle]).last;
      final text = billReminderText(
        'en',
        PlannedBillReminder(
          rule: payout,
          dueDate: DateTime(2027, 1, 5),
          fireAt: DateTime(2027, 1, 4, 10),
        ),
        showName: false,
      );
      expect(text.body, 'Your circle has a date tomorrow');
    });
  });
}
