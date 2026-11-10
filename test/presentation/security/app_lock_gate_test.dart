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
          child: const AppLockGate(
            child: Text('balance 1,000', key: ValueKey('content')),
          ),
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
}
