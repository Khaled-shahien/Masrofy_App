import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/notifications/reminder_settings_store.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/screens/settings/bill_reminder_settings_card.dart';

import '../../../support/fake_notification_gateway.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    InMemoryReminderSettingsStore store,
    FakeNotificationGateway gateway,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: BillReminderSettingsCard(
              store: store,
              permissions: gateway,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('stays off and explains when permission is denied', (
    tester,
  ) async {
    final store = InMemoryReminderSettingsStore();
    final gateway = FakeNotificationGateway(grant: false);
    await pump(tester, store, gateway);

    await tester.tap(find.byKey(const ValueKey('bill-reminders-switch')));
    await tester.pumpAndSettle();

    expect(gateway.permissionRequests, 1);
    expect(store.billReminders.enabled, isFalse);
    expect(find.textContaining('turned off in your phone'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('bill-reminder-days-field')),
      findsNothing,
    );
  });

  testWidgets('enables reminders and saves the chosen timing', (tester) async {
    final store = InMemoryReminderSettingsStore();
    final gateway = FakeNotificationGateway();
    await pump(tester, store, gateway);

    await tester.tap(find.byKey(const ValueKey('bill-reminders-switch')));
    await tester.pumpAndSettle();
    expect(store.billReminders.enabled, isTrue);

    await tester.tap(find.byKey(const ValueKey('bill-reminder-days-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 days before').last);
    await tester.pumpAndSettle();

    expect(store.billReminders.daysBefore, 3);
    expect(find.textContaining('Amounts are never shown'), findsOneWidget);
  });
}
