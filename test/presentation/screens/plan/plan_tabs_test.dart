import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/app/masrofy_app.dart';
import 'package:masrofy/core/security/biometric_authentication_service.dart';
import 'package:masrofy/core/security/secure_value_store.dart';
import 'package:masrofy/core/settings/app_settings_store.dart';
import 'package:masrofy/di/service_locator.dart';
import 'package:masrofy/domain/entities/debt.dart';
import 'package:masrofy/domain/repositories/record_store.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/presentation/screens/plan/plan_screen.dart';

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
    final day = DateTime(2026, 12);
    await serviceLocator<RecordStore<Debt>>().save(
      Debt(
        id: 'debt',
        personName: 'Mona',
        direction: DebtDirection.owedToMe,
        entries: [
          DebtEntry(
            id: 'entry',
            kind: DebtEntryKind.principal,
            amount: Money.fromMajor(300),
            date: day,
          ),
        ],
        createdAt: day,
        updatedAt: day,
      ),
    );
  });

  tearDown(serviceLocator.reset);

  testWidgets('Home opens the right Plan tab every time, not only once', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(430, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MasrofyApp());
    await tester.pumpAndSettle();

    int shownTab() => tester
        .widget<TabBar>(
          find.descendant(
            of: find.byType(PlanScreen),
            matching: find.byType(TabBar),
          ),
        )
        .controller!
        .index;

    // First visit through the navigation bar.
    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();
    expect(shownTab(), 0);

    for (var visit = 0; visit < 2; visit++) {
      await tester.tap(find.byIcon(Icons.home_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.handshake_outlined));
      await tester.pumpAndSettle();
      expect(shownTab(), 3, reason: 'visit $visit');

      // Leave the debts tab, so the next request differs from what shows.
      await tester.tap(find.text('Goals'));
      await tester.pumpAndSettle();
      expect(shownTab(), 2);
    }
  });
}
