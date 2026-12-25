import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/app/masrofy_app.dart';
import 'package:masrofy/core/security/biometric_authentication_service.dart';
import 'package:masrofy/core/security/secure_value_store.dart';
import 'package:masrofy/core/settings/app_settings_store.dart';
import 'package:masrofy/di/service_locator.dart';
import 'package:masrofy/presentation/tour/guided_tour_controller.dart';

import '../../support/accounts_test_support.dart';

void main() {
  tearDown(serviceLocator.reset);

  Future<InMemoryGuidedTourStore> start(
    WidgetTester tester, {
    String locale = 'en',
    bool seen = false,
    Size size = const Size(412, 915),
  }) async {
    final store = InMemoryGuidedTourStore(seen: seen);
    serviceLocator
      ..registerSingleton<SecureValueStore>(InMemorySecureValueStore())
      ..registerSingleton<BiometricAuthenticationService>(
        InMemoryBiometricAuthenticationService(),
      )
      ..registerSingleton<GuidedTourController>(GuidedTourController(store));
    final settings = InMemoryAppSettingsStore();
    await settings.migrateOnboardingState(existingInstallation: true);
    await settings.saveLocaleCode(locale);
    serviceLocator.registerSingleton<AppSettingsStore>(settings);
    await configureDependencies(
      existingInstallation: true,
      allowInMemoryStores: true,
    );
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(withTestAccounts(const MasrofyApp()));
    await tester.pumpAndSettle();
    return store;
  }

  String title(WidgetTester tester) => tester
      .widget<Text>(find.byKey(const ValueKey('guided-tour-title')))
      .data!;

  testWidgets('first open walks through every part, once', (tester) async {
    final store = await start(tester);
    expect(title(tester), 'Welcome to Masrofy');

    final seen = <String>[];
    while (true) {
      seen.add(title(tester));
      final isLast = find.text('Got it').evaluate().isNotEmpty;
      await tester.tap(find.byKey(const ValueKey('guided-tour-next')));
      await tester.pumpAndSettle();
      if (isLast) {
        break;
      }
    }
    expect(seen, [
      'Welcome to Masrofy',
      'Add money in or out',
      'Home',
      'Activity',
      'Accounts',
      'Plan',
      'Reports',
      'Settings',
      'You’re all set',
    ]);
    expect(find.byKey(const ValueKey('guided-tour-card')), findsNothing);
    expect(store.seen, isTrue);

    // Not shown again on the next start.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(withTestAccounts(const MasrofyApp()));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('guided-tour-card')), findsNothing);
  });

  testWidgets('skip ends it; Settings replays it on the main screen', (
    tester,
  ) async {
    final store = await start(tester);
    await tester.tap(find.byKey(const ValueKey('guided-tour-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('guided-tour-back')));
    await tester.pumpAndSettle();
    expect(title(tester), 'Welcome to Masrofy');
    await tester.tap(find.byKey(const ValueKey('guided-tour-skip')));
    await tester.pumpAndSettle();
    expect(store.seen, isTrue);

    await tester.tap(find.byKey(const ValueKey('shell-settings-button')));
    await tester.pumpAndSettle();
    final replay = find.byKey(const ValueKey('settings-replay-tour-tile'));
    await tester.scrollUntilVisible(replay, 200);
    await tester.ensureVisible(replay);
    await tester.pumpAndSettle();
    await tester.tap(replay);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('settings-replay-tour-tile')),
      findsNothing,
    );
    expect(title(tester), 'Welcome to Masrofy');
  });

  testWidgets('tour meets accessibility guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    await start(tester);
    await tester.tap(find.byKey(const ValueKey('guided-tour-next')));
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });

  testWidgets('fits at 200 % text in Arabic on a small phone', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await start(tester, locale: 'ar', size: const Size(360, 780));
    for (var step = 0; step < 9; step++) {
      expect(tester.takeException(), isNull, reason: 'step $step');
      await tester.tap(find.byKey(const ValueKey('guided-tour-next')));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey('guided-tour-card')), findsNothing);
  });

  testWidgets('wide layouts highlight the navigation rail', (tester) async {
    await start(tester, size: const Size(1000, 800));
    final seen = <String>[];
    for (var step = 0; step < 9; step++) {
      if (find.byKey(const ValueKey('guided-tour-card')).evaluate().isEmpty) {
        break;
      }
      seen.add(title(tester));
      await tester.tap(find.byKey(const ValueKey('guided-tour-next')));
      await tester.pumpAndSettle();
    }
    expect(seen, contains('Reports'));
    expect(tester.takeException(), isNull);
  });
}
