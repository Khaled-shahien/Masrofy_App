import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:masrofy/app/masrofy_app.dart';
import 'package:masrofy/core/security/biometric_authentication_service.dart';
import 'package:masrofy/core/security/secure_value_store.dart';
import 'package:masrofy/core/settings/app_settings_store.dart';
import 'package:masrofy/di/service_locator.dart';
import 'package:masrofy/domain/repositories/transaction_repository.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/presentation/widgets/empty_state.dart';

/// Critical journey on a real device/emulator, with in-memory stores so it
/// never touches a user's data: add an expense typed with Arabic digits,
/// find it in History, delete it and undo the deletion.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    serviceLocator
      ..registerSingleton<SecureValueStore>(InMemorySecureValueStore())
      ..registerSingleton<BiometricAuthenticationService>(
        InMemoryBiometricAuthenticationService(),
      );
    final settings = InMemoryAppSettingsStore();
    await settings.migrateOnboardingState(existingInstallation: true);
    await settings.saveLocaleCode('en');
    serviceLocator.registerSingleton<AppSettingsStore>(settings);
    await configureDependencies(
      existingInstallation: true,
      allowInMemoryStores: true,
    );
  });

  tearDown(serviceLocator.reset);

  testWidgets('add, find, delete and undo a transaction', (tester) async {
    await tester.pumpWidget(const MasrofyApp());
    await tester.pumpAndSettle();

    // Add from the empty dashboard.
    await tester.tap(
      find.descendant(
        of: find.byType(EmptyState),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('transaction_amount_field')),
      '١٬٢٥٠٫٥',
    );
    final category = find.byKey(
      const ValueKey('category-tile-expense_transport'),
    );
    await tester.ensureVisible(category);
    await tester.tap(category);
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final save = find.byKey(const ValueKey('save_transaction_button'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    final repository = serviceLocator<TransactionRepository>();
    final saved = await repository.getTransactions();
    expect(saved.single.amount, const Money.minor(125050));

    // The "saved" snackbar lifts the add button higher over the list.
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
        .clearSnackBars();
    await tester.pumpAndSettle();

    // History shows it.
    await tester.tap(find.byIcon(Icons.receipt_long_outlined));
    await tester.pumpAndSettle();
    expect(find.textContaining('1,250.50'), findsWidgets);

    // On a phone-sized screen the floating add button can sit over the
    // row; like a user, scroll the list end above it (the list keeps
    // AppSpacing.bottomNavigationClearance free below its last row).
    final row = find.byKey(ValueKey('swipe-${saved.single.id}'));
    await tester.drag(
      find.ancestor(of: row, matching: find.byType(Scrollable)).first,
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();

    // Swipe away, confirm, and undo.
    await tester.fling(row, const Offset(-400, 0), 1200);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(await repository.getTransactions(), isEmpty);

    await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
    await tester.pumpAndSettle();
    final restored = await repository.getTransactions();
    expect(restored.single.id, saved.single.id);
    expect(restored.single.amount, const Money.minor(125050));
  });
}
