import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/app/masrofy_app.dart';
import 'package:masrofy/core/security/biometric_authentication_service.dart';
import 'package:masrofy/core/security/secure_value_store.dart';
import 'package:masrofy/core/settings/app_settings_store.dart';
import 'package:masrofy/di/service_locator.dart';
import 'package:masrofy/domain/repositories/transaction_repository.dart';

import '../../../support/accounts_test_support.dart';

void main() {
  tearDown(serviceLocator.reset);

  testWidgets('try sample data from Home, then remove it', (tester) async {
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
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(withTestAccounts(const MasrofyApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('demo-load-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('demo-data-banner')), findsOneWidget);
    expect(
      await serviceLocator<TransactionRepository>().getTransactions(),
      isNotEmpty,
    );

    await tester.tap(find.byKey(const ValueKey('demo-remove-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('demo-remove-confirm')));
    await tester.pumpAndSettle();

    expect(
      await serviceLocator<TransactionRepository>().getTransactions(),
      isEmpty,
    );
    expect(find.byKey(const ValueKey('demo-load-button')), findsOneWidget);
  });
}
