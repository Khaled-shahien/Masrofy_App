import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/app/masrofy_app.dart';
import 'package:masrofy/core/security/biometric_authentication_service.dart';
import 'package:masrofy/core/security/secure_value_store.dart';
import 'package:masrofy/core/settings/app_settings_store.dart';
import 'package:masrofy/di/service_locator.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/repositories/transaction_repository.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/presentation/cubits/security/app_lock_cubit.dart';
import 'package:masrofy/presentation/screens/history/activity_calendar.dart';
import 'package:masrofy/presentation/screens/reports/reports_screen.dart';

/// Moving between tabs, in the whole app.
void main() {
  setUp(() async {
    final settings = InMemoryAppSettingsStore();
    await settings.migrateOnboardingState(existingInstallation: true);
    await settings.saveLocaleCode('en');
    serviceLocator
      ..registerSingleton<SecureValueStore>(InMemorySecureValueStore())
      ..registerSingleton<BiometricAuthenticationService>(
        InMemoryBiometricAuthenticationService(),
      )
      ..registerSingleton<AppSettingsStore>(settings);
    await configureDependencies(
      existingInstallation: true,
      allowInMemoryStores: true,
    );
    final now = DateTime.now();
    await serviceLocator<TransactionRepository>().saveTransaction(
      FinancialTransaction(
        id: 'tx',
        type: TransactionType.expense,
        amount: Money.fromMajor(10),
        categoryId: 'expense_food_drink',
        date: now,
        createdAt: now,
        updatedAt: now,
        note: 'Bread',
      ),
    );
  });

  tearDown(serviceLocator.reset);

  Future<void> openTab(WidgetTester tester, IconData icon) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(icon),
      ),
    );
    await tester.pumpAndSettle();
  }

  int currentTab(WidgetTester tester) =>
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(430, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MasrofyApp());
    await tester.pumpAndSettle();
  }

  testWidgets('a report category opens its transactions, not the calendar '
      'left open there, and Back returns to the report', (tester) async {
    await pumpApp(tester);
    await openTab(tester, Icons.receipt_long_outlined);
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityCalendar), findsOneWidget);

    await openTab(tester, Icons.pie_chart_outline);
    final category = find.textContaining('of expenses');
    await tester.scrollUntilVisible(
      category,
      300,
      scrollable: find
          .descendant(
            of: find.byType(ReportsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(category);
    await tester.pumpAndSettle();
    expect(currentTab(tester), 1);
    expect(find.byType(ActivityCalendar), findsNothing);
    expect(find.textContaining('Bread'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(currentTab(tester), 4);
  });

  testWidgets('Back walks back through the tabs and leaves from Home', (
    tester,
  ) async {
    var left = false;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        left = left || call.method == 'SystemNavigator.pop';
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpApp(tester);
    await openTab(tester, Icons.account_balance_wallet_outlined);
    await openTab(tester, Icons.event_note_outlined);

    for (final tab in [2, 0]) {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(currentTab(tester), tab);
      expect(left, isFalse);
    }
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(left, isTrue);
  });

  testWidgets(
    'Back on the lock screen leaves the app and keeps the open form',
    (
      tester,
    ) async {
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpApp(tester);
      final lock = tester
          .element(find.byType(NavigationBar))
          .read<AppLockCubit>();
      await tester.runAsync(() => lock.setupPin('482615'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      final amount = find.byKey(const ValueKey('transaction_amount_field'));
      await tester.enterText(amount, '64');

      lock.lock();
      await tester.pumpAndSettle();
      expect(amount, findsNothing);
      calls.clear();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(calls, contains('SystemNavigator.pop'));

      await tester.runAsync(() => lock.unlock('482615'));
      await tester.pumpAndSettle();
      expect(amount, findsOneWidget);
      expect(find.text('64'), findsOneWidget);
    },
  );
}
