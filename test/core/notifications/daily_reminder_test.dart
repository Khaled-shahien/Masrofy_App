import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/notifications/bill_reminder_planner.dart';
import 'package:masrofy/core/notifications/bill_reminder_sync.dart';
import 'package:masrofy/core/notifications/daily_reminder_planner.dart';
import 'package:masrofy/core/notifications/notification_gateway.dart';
import 'package:masrofy/core/notifications/reminder_settings_store.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/recurring_payment.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/presentation/notifications/bill_reminder_text.dart';

import '../../support/fake_notification_gateway.dart';

final _now = DateTime(2026, 12, 25, 12);

FinancialTransaction _recorded(DateTime at) => FinancialTransaction(
  id: 't$at',
  type: TransactionType.expense,
  amount: Money.fromMajor(10),
  categoryId: 'c',
  // Dated back: what counts is that the app was used today.
  date: DateTime(2026, 12, 20),
  createdAt: at,
  updatedAt: at,
);

RecurringPayment _bill(int i) => RecurringPayment(
  id: 'bill-$i',
  title: 'Bill $i',
  type: TransactionType.expense,
  amount: Money.fromMajor(100),
  categoryId: 'c',
  frequency: RecurrenceFrequency.monthly,
  startDate: DateTime(2027, 1, 1 + i),
  createdAt: _now,
  updatedAt: _now,
);

void main() {
  group('planDailyReminders', () {
    const on = DailyReminderSettings(enabled: true);

    test('plans a week at the chosen hour', () {
      final plan = planDailyReminders(
        settings: on,
        lastRecordedAt: DateTime(2026, 12, 24, 22),
        now: _now,
      );
      expect(plan.first, DateTime(2026, 12, 25, 21));
      expect(plan.last, DateTime(2026, 12, 31, 21));
      expect(plan, hasLength(dailyReminderDays));
    });

    test('skips a day that already has an entry, and hours gone by', () {
      final recorded = planDailyReminders(
        settings: on,
        lastRecordedAt: DateTime(2026, 12, 25, 9),
        now: _now,
      );
      expect(recorded.first, DateTime(2026, 12, 26, 21));

      final late = planDailyReminders(
        settings: on,
        lastRecordedAt: null,
        now: DateTime(2026, 12, 25, 21),
      );
      expect(late.first, DateTime(2026, 12, 26, 21));
    });

    test('plans nothing when off', () {
      expect(
        planDailyReminders(
          settings: const DailyReminderSettings(),
          lastRecordedAt: null,
          now: _now,
        ),
        isEmpty,
      );
    });
  });

  group('sync', () {
    late FakeNotificationGateway gateway;
    late InMemoryReminderSettingsStore settings;
    late List<FinancialTransaction> transactions;
    late List<RecurringPayment> rules;

    BillReminderSync build() => BillReminderSync(
      gateway: gateway,
      settings: settings,
      rules: () async => rules,
      transactions: () async => transactions,
      hideNames: () async => false,
      text: (reminder, {required showName}) =>
          billReminderText('en', reminder, showName: showName),
      dailyText: () => dailyReminderText('en'),
      now: () => _now,
    );

    setUp(() {
      gateway = FakeNotificationGateway();
      settings = InMemoryReminderSettingsStore();
      transactions = [];
      rules = [];
    });

    Iterable<ScheduledNotification> daily() => gateway.pending.values.where(
      (n) => n.channel == ReminderChannel.daily,
    );

    test('works without bill reminders and opens the add sheet', () async {
      await settings.saveDailyReminder(
        const DailyReminderSettings(enabled: true),
      );
      await build().sync();
      expect(daily(), hasLength(7));
      expect(daily().first.payload, BillReminderSync.dailyPayload);
    });

    test("recording something cancels only today's reminder", () async {
      await settings.saveDailyReminder(
        const DailyReminderSettings(enabled: true),
      );
      final sync = build();
      await sync.sync();
      gateway.calls.clear();

      transactions = [_recorded(_now)];
      await sync.sync();
      expect(daily(), hasLength(6));
      expect(gateway.calls, hasLength(1));
      expect(gateway.calls.single, startsWith('cancel:'));
    });

    test('turning it off leaves bill reminders alone', () async {
      rules = [_bill(1)];
      await settings.saveBillReminders(
        const BillReminderSettings(enabled: true),
      );
      await settings.saveDailyReminder(
        const DailyReminderSettings(enabled: true),
      );
      final sync = build();
      await sync.sync();
      final all = gateway.pending.length;

      await settings.saveDailyReminder(const DailyReminderSettings());
      await sync.sync();
      expect(daily(), isEmpty);
      expect(gateway.pending, hasLength(all - 7));
    });

    test('both kinds together stay under the iOS limit of 64', () async {
      rules = [for (var i = 0; i < 28; i++) _bill(i)];
      await settings.saveBillReminders(
        const BillReminderSettings(enabled: true),
      );
      await settings.saveDailyReminder(
        const DailyReminderSettings(enabled: true),
      );
      await build().sync();
      expect(gateway.pending.length, 57);
    });
  });
}
