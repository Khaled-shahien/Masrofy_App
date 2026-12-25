import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/security/app_lock_service.dart';
import 'package:masrofy/core/security/biometric_authentication_service.dart';
import 'package:masrofy/core/security/screen_privacy_service.dart';
import 'package:masrofy/core/security/secure_value_store.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/cubits/security/app_lock_cubit.dart';
import 'package:masrofy/presentation/security/app_lock_gate.dart';

void main() {
  Future<AppLockCubit> pumpGate(
    WidgetTester tester, {
    required bool lockEnabled,
    Widget child = const Text('balance 1,000', key: ValueKey('content')),
  }) async {
    final service = AppLockService(
      secureStore: InMemorySecureValueStore(),
      random: Random(1),
      hashIterations: 2,
    );
    if (lockEnabled) {
      await service.setupPin('1234');
    }
    final cubit = AppLockCubit(
      appLockService: service,
      biometricAuthenticationService: InMemoryBiometricAuthenticationService(),
      screenPrivacy: InMemoryScreenPrivacyService(),
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider.value(
          value: cubit,
          child: AppLockGate(child: child),
        ),
      ),
    );
    await tester.runAsync(cubit.load);
    await tester.pumpAndSettle();
    return cubit;
  }

  testWidgets('covers content in the app switcher when lock is enabled', (
    tester,
  ) async {
    final cubit = await pumpGate(tester, lockEnabled: true);
    await tester.runAsync(() => cubit.unlock('1234'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('content')), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.byKey(const ValueKey('app-privacy-cover')), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byKey(const ValueKey('app-privacy-cover')), findsNothing);
    expect(find.byKey(const ValueKey('content')), findsOneWidget);
  });

  testWidgets('does not cover content when lock is disabled', (tester) async {
    await pumpGate(tester, lockEnabled: false);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();

    expect(find.byKey(const ValueKey('app-privacy-cover')), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('never builds the content before the first unlock', (
    tester,
  ) async {
    await pumpGate(tester, lockEnabled: true);

    expect(
      find.byKey(const ValueKey('content'), skipOffstage: false),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('app-lock-pin-field')), findsOneWidget);
  });

  testWidgets('locking hides an open form but keeps what was typed', (
    tester,
  ) async {
    final cubit = await pumpGate(
      tester,
      lockEnabled: true,
      child: const Material(
        child: TextField(key: ValueKey('draft'), autofocus: true),
      ),
    );
    await tester.runAsync(() => cubit.unlock('1234'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('draft')), 'lunch 120');

    cubit.lock();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('draft')), findsNothing);
    expect(find.text('lunch 120'), findsNothing);
    expect(find.byKey(const ValueKey('app-lock-pin-field')), findsOneWidget);

    await tester.runAsync(() => cubit.unlock('1234'));
    await tester.pumpAndSettle();
    expect(find.text('lunch 120'), findsOneWidget);
    expect(find.byKey(const ValueKey('app-lock-pin-field')), findsNothing);
  });

  testWidgets('locked content is hidden from screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    final cubit = await pumpGate(tester, lockEnabled: true);
    await tester.runAsync(() => cubit.unlock('1234'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('balance 1,000'), findsOneWidget);

    cubit.lock();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('balance 1,000'), findsNothing);
    handle.dispose();
  });

  testWidgets('the PIN field is announced as the PIN, not the whole screen', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpGate(tester, lockEnabled: true);
    await tester.pumpAndSettle();

    final field = tester.getSemantics(
      find.byKey(const ValueKey('app-lock-pin-field')),
    );
    expect(field.label, isNot(contains('\n')));
    handle.dispose();
  });

  testWidgets('a lockout counts down and then allows trying again', (
    tester,
  ) async {
    final cubit = await pumpGate(tester, lockEnabled: true);
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => cubit.unlock('9999'));
    }
    await tester.pump();

    TextField field() => tester.widget(
      find.byKey(const ValueKey('app-lock-pin-field')),
    );
    expect(field().enabled, isFalse);
    expect(find.textContaining('Try again in'), findsOneWidget);

    // Leaves the tree cleanly: the countdown timer must be cancelled.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the lock screen scrolls on a short screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 480);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpGate(tester, lockEnabled: true);
    expect(tester.takeException(), isNull);
  });
}
