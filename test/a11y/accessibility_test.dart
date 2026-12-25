import 'package:flutter/material.dart';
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
import '../support/accounts_test_support.dart';
import '../support/painted_text_contrast_guideline.dart';

/// Accessibility floor for every main screen: tap targets, labels and
/// contrast in both languages and themes, and no overflow at 200% text.
void main() {
  const tabs = <IconData>[
    Icons.home,
    Icons.receipt_long_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.event_note_outlined,
    Icons.pie_chart_outline,
    Icons.settings_outlined,
  ];

  Future<void> setUpApp({required String locale, ThemeMode? theme}) async {
    serviceLocator
      ..registerSingleton<SecureValueStore>(InMemorySecureValueStore())
      ..registerSingleton<BiometricAuthenticationService>(
        InMemoryBiometricAuthenticationService(),
      );
    final settings = InMemoryAppSettingsStore();
    await settings.migrateOnboardingState(existingInstallation: true);
    await settings.saveLocaleCode(locale);
    if (theme != null) {
      await settings.saveThemeMode(theme);
    }
    serviceLocator.registerSingleton<AppSettingsStore>(settings);
    await configureDependencies(
      existingInstallation: true,
      allowInMemoryStores: true,
    );
    final now = DateTime.now();
    final repository = serviceLocator<TransactionRepository>();
    for (final (index, type, category) in [
      (1, TransactionType.expense, 'expense_food_drink'),
      (2, TransactionType.income, 'income_salary'),
      (3, TransactionType.expense, 'expense_transport'),
    ]) {
      await repository.saveTransaction(
        FinancialTransaction(
          id: 'tx-$index',
          type: type,
          amount: Money.fromMajor(index * 125.5),
          categoryId: category,
          date: now,
          createdAt: now,
          updatedAt: now,
          note: 'Note $index',
        ),
      );
    }
  }

  tearDown(serviceLocator.reset);

  Future<void> visitTabs(
    WidgetTester tester,
    Future<void> Function(int index) check,
  ) async {
    for (var index = 0; index < tabs.length; index++) {
      // Icons repeat inside pages, so look only at the shell's controls. A
      // missing one must fail: this list once went stale and two tabs were
      // silently never checked.
      final isTab = tabs[index] != Icons.settings_outlined;
      final destination = find.descendant(
        of: find.byType(isTab ? NavigationBar : AppBar),
        matching: find.byIcon(tabs[index]),
      );
      await tester.tap(destination);
      await tester.pumpAndSettle();
      await check(index);
      // The Activity tab's calendar view gets the same checks.
      final calendar = find.byIcon(Icons.calendar_month_outlined);
      if (index == 1 && tester.any(calendar)) {
        await tester.tap(calendar.first);
        await tester.pumpAndSettle();
        await check(index);
      }
    }
  }

  for (final locale in ['ar', 'en']) {
    for (final theme in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('meets tap-target, label and contrast guidelines '
          '($locale, ${theme.name})', (tester) async {
        await setUpApp(locale: locale, theme: theme);
        final handle = tester.ensureSemantics();
        _useViewSize(tester, const Size(412, 915));
        await tester.pumpWidget(withTestAccounts(const MasrofyApp()));
        await tester.pumpAndSettle();

        await visitTabs(tester, (index) async {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(
            tester,
            meetsGuideline(const PaintedTextContrastGuideline()),
          );
        });
        handle.dispose();
      });
    }

    testWidgets('lays out at 200% text scale without overflow ($locale)', (
      tester,
    ) async {
      await setUpApp(locale: locale);
      _useViewSize(tester, const Size(360, 780));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(withTestAccounts(const MasrofyApp()));
      await tester.pumpAndSettle();

      await visitTabs(tester, (index) async {
        expect(tester.takeException(), isNull, reason: 'tab $index');
      });
    });
  }
}

/// Sets the logical size seen by both layout and MediaQuery.
void _useViewSize(WidgetTester tester, Size size) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
}
