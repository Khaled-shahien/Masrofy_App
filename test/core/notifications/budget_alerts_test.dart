import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/notifications/budget_alert_planner.dart';
import 'package:masrofy/core/notifications/budget_alert_service.dart';
import 'package:masrofy/core/notifications/reminder_settings_store.dart';
import 'package:masrofy/domain/entities/budget.dart';
import 'package:masrofy/domain/entities/budget_period.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/budgets/calculate_budget_progress.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/notifications/budget_alert_text.dart';
import 'package:masrofy/presentation/screens/settings/bill_reminder_settings_card.dart';

import '../../support/fake_notification_gateway.dart';

final _created = DateTime(2026, 11);

Budget _monthly({bool archived = false}) => Budget(
  id: 'food-nov',
  categoryId: 'food',
  amount: const Money.minor(100000),
  period: const BudgetPeriod(year: 2026, month: 11),
  isArchived: archived,
  createdAt: _created,
  updatedAt: _created,
);

Budget _weekly() => Budget(
  id: 'fun-weekly',
  categoryId: 'fun',
  amount: const Money.minor(10000),
  period: const BudgetPeriod(year: 2026, month: 11),
  cadence: BudgetCadence.weekly,
  startDate: DateTime(2026, 11, 7),
  createdAt: _created,
  updatedAt: _created,
);

FinancialTransaction _spend(String id, String category, DateTime d, int m) =>
    FinancialTransaction(
      id: id,
      type: TransactionType.expense,
      amount: Money.minor(m),
      categoryId: category,
      date: d,
      createdAt: d,
      updatedAt: d,
    );

void main() {
  group('planner', () {
    List<PlannedBudgetAlert> plan(
      List<FinancialTransaction> spending, {
      Set<String> sent = const {},
      DateTime? now,
      List<Budget>? budgets,
    }) {
      final day = now ?? DateTime(2026, 11, 18, 12);
      return planBudgetAlerts(
        progress: const CalculateBudgetProgress()(
          budgets: budgets ?? [_monthly()],
          transactions: spending,
          reference: day,
          firstWeekday: DateTime.saturday,
        ),
        sent: sent,
        now: day,
      );
    }

    test('nothing below 80 %, then nearly used, then exceeded', () {
      expect(
        plan([_spend('a', 'food', DateTime(2026, 11, 3), 79999)]),
        isEmpty,
      );
      final nearly = plan([_spend('a', 'food', DateTime(2026, 11, 3), 80000)]);
      expect(nearly.single.level, BudgetAlertLevel.nearlyUsed);
      expect(nearly.single.key, 'food-nov|2026-11-01|nearlyUsed');

      final over = plan(
        [_spend('a', 'food', DateTime(2026, 11, 3), 100000)],
        sent: coveredBudgetAlertKeys(nearly),
      );
      expect(over.single.level, BudgetAlertLevel.exceeded);
    });

    test('jumping past the limit alerts once and covers both levels', () {
      final alerts = plan([_spend('a', 'food', DateTime(2026, 11, 3), 150000)]);
      expect(alerts.single.level, BudgetAlertLevel.exceeded);
      final covered = coveredBudgetAlertKeys(alerts);
      expect(covered, hasLength(2));
      expect(
        plan(
          [_spend('a', 'food', DateTime(2026, 11, 3), 150000)],
          sent: covered,
        ),
        isEmpty,
      );
    });

    test('a new week can alert again; archived budgets never do', () {
      final week1 = plan(
        [_spend('a', 'fun', DateTime(2026, 11, 15), 9000)],
        budgets: [_weekly()],
      );
      expect(week1.single.key, 'fun-weekly|2026-11-14|nearlyUsed');
      final week2 = plan(
        [_spend('b', 'fun', DateTime(2026, 11, 22), 9000)],
        budgets: [_weekly()],
        sent: coveredBudgetAlertKeys(week1),
        now: DateTime(2026, 11, 23),
      );
      expect(week2.single.key, 'fun-weekly|2026-11-21|nearlyUsed');

      expect(
        plan(
          [_spend('a', 'food', DateTime(2026, 11, 3), 150000)],
          budgets: [_monthly(archived: true)],
        ),
        isEmpty,
      );
    });

    test('old keys are forgotten; IDs are stable 31-bit numbers', () {
      final keys = {
        'x|2026-01-01|exceeded',
        'y|2026-11-01|exceeded',
        'garbage',
      };
      expect(pruneBudgetAlertKeys(keys, DateTime(2026, 11, 30)), {
        'y|2026-11-01|exceeded',
      });
      final id = budgetAlertNotificationId('y|2026-11-01|exceeded');
      expect(id, budgetAlertNotificationId('y|2026-11-01|exceeded'));
      expect(id, inInclusiveRange(0, 0x7FFFFFFF));
    });
  });

  group('service', () {
    late FakeNotificationGateway gateway;
    late InMemoryReminderSettingsStore settings;
    late List<FinancialTransaction> spending;
    var hide = false;

    BudgetAlertService service() => BudgetAlertService(
      gateway: gateway,
      settings: settings,
      budgets: () async => [_monthly()],
      transactions: () async => spending,
      firstWeekday: () => DateTime.saturday,
      hideNames: () async => hide,
      categoryName: (id) async => id == 'food' ? 'Food' : null,
      text: (alert, {required categoryName}) =>
          budgetAlertText('en', alert, categoryName: categoryName),
      now: () => DateTime(2026, 11, 18, 12),
    );

    setUp(() {
      gateway = FakeNotificationGateway();
      settings = InMemoryReminderSettingsStore();
      spending = [_spend('a', 'food', DateTime(2026, 11, 3), 85000)];
      hide = false;
    });

    test('off by default, so nothing is shown', () async {
      await service().check();
      expect(gateway.shown, isEmpty);
    });

    test('shows once, without amounts, and never twice', () async {
      await settings.saveBudgetAlerts(enabled: true);
      final alerts = service();
      await Future.wait([alerts.check(), alerts.check()]);
      final shown = gateway.shown.single;
      expect(shown.title, 'Budget almost used');
      expect(shown.body, 'Food: 80% used');
      expect(shown.body, isNot(contains('850')));
      expect(shown.payload, BudgetAlertService.payload);
      expect(gateway.pending, isEmpty);

      spending = [
        ...spending,
        _spend('b', 'food', DateTime(2026, 11, 10), 20000),
      ];
      await alerts.check();
      expect(gateway.shown.last.title, 'Budget exceeded');
      expect(gateway.shown, hasLength(2));
    });

    test('hides the category name when names must stay private', () async {
      hide = true;
      await settings.saveBudgetAlerts(enabled: true);
      await service().check();
      expect(gateway.shown.single.body, 'One of your budgets is 80% used');
    });

    test('turning alerts on does not report what already happened', () async {
      final alerts = service();
      await alerts.baseline();
      await settings.saveBudgetAlerts(enabled: true);
      await alerts.check();
      expect(gateway.shown, isEmpty);
    });
  });

  testWidgets('the switch asks permission and records a baseline', (
    tester,
  ) async {
    final gateway = FakeNotificationGateway(grant: false);
    final settings = InMemoryReminderSettingsStore();
    final alerts = BudgetAlertService(
      gateway: gateway,
      settings: settings,
      budgets: () async => [_monthly()],
      transactions: () async => [
        _spend('a', 'food', DateTime(2026, 11, 3), 150000),
      ],
      firstWeekday: () => DateTime.saturday,
      hideNames: () async => false,
      categoryName: (_) async => 'Food',
      text: (alert, {required categoryName}) =>
          budgetAlertText('en', alert, categoryName: categoryName),
      now: () => DateTime(2026, 11, 18),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BillReminderSettingsCard(
            store: settings,
            permissions: gateway,
            budgetAlerts: alerts,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('budget-alerts-switch')));
    await tester.pumpAndSettle();
    expect(settings.budgetAlertsEnabled, isFalse);

    gateway.grant = true;
    await tester.tap(find.byKey(const ValueKey('budget-alerts-switch')));
    await tester.pumpAndSettle();
    expect(settings.budgetAlertsEnabled, isTrue);
    expect(settings.sentBudgetAlerts, hasLength(2));
    expect(gateway.shown, isEmpty);
  });
}
