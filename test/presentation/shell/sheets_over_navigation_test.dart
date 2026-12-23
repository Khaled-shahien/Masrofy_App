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

/// Sheets once opened inside a tab, below the shell: the floating Add button
/// covered "Delete transaction". Runs the whole app, because single-screen
/// tests have no shell to be covered by.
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

  for (final scale in [1.0, 2.0]) {
    testWidgets('every sheet opens above the navigation and Add buttons '
        '(text at ${(scale * 100).round()}%)', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view
        ..physicalSize = const Size(430, 1000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MasrofyApp());
      await tester.pumpAndSettle();

      Future<void> expectCovered(String what, Finder opener) async {
        await tester.ensureVisible(opener);
        await tester.pumpAndSettle();
        await tester.tap(opener);
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget, reason: what);
        expect(tester.takeException(), isNull, reason: what);
        expect(
          find.byType(FloatingActionButton).hitTestable(),
          findsNothing,
          reason: what,
        );
        expect(
          find.byType(NavigationBar).hitTestable(),
          findsNothing,
          reason: what,
        );
        Navigator.of(tester.element(find.byType(BottomSheet))).pop();
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsNothing, reason: what);
      }

      Future<void> openTab(IconData icon) async {
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.byIcon(icon),
          ),
        );
        await tester.pumpAndSettle();
      }

      await openTab(Icons.receipt_long_outlined);
      await expectCovered('details', find.textContaining('Bread'));
      await openTab(Icons.account_balance_wallet_outlined);
      await expectCovered(
        'account',
        find.byKey(const ValueKey('accounts-add-button')),
      );
      await openTab(Icons.event_note_outlined);
      await expectCovered(
        'budget',
        find.byKey(const ValueKey('add-budget-empty-button')),
      );
      for (final (tab, button) in [
        ('Bills', 'bills-add-button'),
        ('Goals', 'goals-add-button'),
        ('Debts', 'debts-add-button'),
      ]) {
        final tabLabel = find.descendant(
          of: find.byType(TabBar),
          matching: find.text(tab),
        );
        await tester.ensureVisible(tabLabel);
        await tester.pumpAndSettle();
        await tester.tap(tabLabel);
        await tester.pumpAndSettle();
        await expectCovered(tab, find.byKey(ValueKey(button)));
      }
    });
  }
}
