import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/security/app_lock_service.dart';
import 'package:masrofy/core/security/biometric_authentication_service.dart';
import 'package:masrofy/core/security/screen_privacy_service.dart';
import 'package:masrofy/core/security/secure_value_store.dart';
import 'package:masrofy/presentation/cubits/security/app_lock_cubit.dart';
import 'package:masrofy/presentation/cubits/security/app_lock_state.dart';

void main() {
  test('loads unlocked when app lock is disabled by default', () async {
    final cubit = _cubit();
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.isEnabled, isFalse);
    expect(cubit.state.isLocked, isFalse);
  });

  test('locks on cold start after setup and unlocks with PIN', () async {
    final service = _service(InMemorySecureValueStore());
    await service.setupPin('1234');
    final cubit = _cubit(service: service);
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state.isLocked, isTrue);

    final failed = await cubit.unlock('0000');
    expect(failed.isSuccess, isFalse);
    expect(cubit.state.isLocked, isTrue);

    final success = await cubit.unlock('1234');
    expect(success.isSuccess, isTrue);
    expect(cubit.state.isLocked, isFalse);
  });

  test('locks on resume after privacy timeout', () async {
    var now = DateTime(2026, 7, 12, 9);
    final service = _service(InMemorySecureValueStore());
    await service.setupPin('1234');
    final biometrics = InMemoryBiometricAuthenticationService(
      availability: const BiometricAvailability.available([]),
      outcome: BiometricAuthenticationOutcome.success,
    );
    final cubit = AppLockCubit(
      appLockService: service,
      biometricAuthenticationService: biometrics,
      now: () => now,
    );
    addTearDown(cubit.close);
    await cubit.load();
    await cubit.unlock('1234');

    cubit.markBackgrounded();
    now = now.add(const Duration(seconds: 31));
    cubit.markResumed();

    expect(cubit.state.isLocked, isTrue);
  });

  test('unlocks with biometrics after PIN setup when available', () async {
    final service = _service(InMemorySecureValueStore());
    await service.setupPin('1234');
    final cubit = _cubit(
      service: service,
      biometrics: InMemoryBiometricAuthenticationService(
        availability: const BiometricAvailability.available([]),
        outcome: BiometricAuthenticationOutcome.success,
      ),
    );
    addTearDown(cubit.close);

    await cubit.load();
    final enabled = await cubit.setBiometricEnabled(
      enabled: true,
      currentPin: '1234',
    );
    expect(enabled, isTrue);

    await cubit.reload();
    expect(cubit.state.isLocked, isTrue);

    final outcome = await cubit.unlockWithBiometrics(
      localizedReason: 'Unlock Masrofy',
    );
    expect(outcome, BiometricAuthenticationOutcome.success);
    expect(cubit.state.isLocked, isFalse);
  });
  test('locks after the timeout across the real resume sequence', () async {
    var now = DateTime(2026, 7, 12, 9);
    final service = _service(InMemorySecureValueStore());
    await service.setupPin('1234');
    final cubit = AppLockCubit(
      appLockService: service,
      biometricAuthenticationService: InMemoryBiometricAuthenticationService(),
      screenPrivacy: InMemoryScreenPrivacyService(),
      now: () => now,
    );
    addTearDown(cubit.close);
    await cubit.load();
    await cubit.unlock('1234');

    // Leaving: inactive -> hidden -> paused.
    cubit
      ..markBackgrounded()
      ..markBackgrounded()
      ..markBackgrounded();
    now = now.add(const Duration(minutes: 10));
    // Returning: Flutter replays hidden -> inactive before resumed.
    cubit
      ..markBackgrounded()
      ..markBackgrounded()
      ..markResumed();

    expect(cubit.state.isLocked, isTrue);
  });

  test('a short interruption does not lock', () async {
    var now = DateTime(2026, 7, 12, 9);
    final service = _service(InMemorySecureValueStore());
    await service.setupPin('1234');
    final cubit = AppLockCubit(
      appLockService: service,
      biometricAuthenticationService: InMemoryBiometricAuthenticationService(),
      screenPrivacy: InMemoryScreenPrivacyService(),
      now: () => now,
    );
    addTearDown(cubit.close);
    await cubit.load();
    await cubit.unlock('1234');

    cubit.markBackgrounded();
    now = now.add(const Duration(seconds: 5));
    cubit.markResumed();
    expect(cubit.state.isLocked, isFalse);

    // The next background period starts fresh after resuming.
    now = now.add(const Duration(minutes: 5));
    cubit.markBackgrounded();
    now = now.add(const Duration(seconds: 5));
    cubit.markResumed();
    expect(cubit.state.isLocked, isFalse);
  });

  test('protects the window only while app lock is enabled', () async {
    final privacy = InMemoryScreenPrivacyService();
    final service = _service(InMemorySecureValueStore());
    final cubit = _cubit(service: service, privacy: privacy);
    addTearDown(cubit.close);

    await cubit.load();
    expect(privacy.requests, isEmpty);

    await cubit.setupPin('1234');
    expect(privacy.isSecure, isTrue);

    await cubit.disable(currentPin: '1234');
    expect(privacy.isSecure, isFalse);
  });

  test(
    'fails closed and recovers when secure storage is unavailable',
    () async {
      final store = _FlakySecureValueStore();
      final service = _service(store);
      await service.setupPin('1234');
      final cubit = _cubit(service: service);
      addTearDown(cubit.close);

      store.failing = true;
      await cubit.load();
      expect(cubit.state.viewStatus, AppLockViewStatus.failure);
      expect(cubit.state.isLocked, isTrue);

      store.failing = false;
      await cubit.load();
      expect(cubit.state.viewStatus, AppLockViewStatus.ready);
      expect(cubit.state.isLocked, isTrue);
    },
  );

  test('stays locked when PIN verification cannot reach storage', () async {
    final store = _FlakySecureValueStore();
    final service = _service(store);
    await service.setupPin('1234');
    final cubit = _cubit(service: service);
    addTearDown(cubit.close);
    await cubit.load();

    store.failing = true;
    final result = await cubit.unlock('1234');

    expect(result.outcome, PinVerificationOutcome.unavailable);
    expect(cubit.state.isLocked, isTrue);
    expect(cubit.state.viewStatus, AppLockViewStatus.ready);
    expect(cubit.state.errorMessage, AppLockCubit.unavailableError);
  });
}

AppLockCubit _cubit({
  AppLockService? service,
  BiometricAuthenticationService? biometrics,
  ScreenPrivacyService? privacy,
}) {
  return AppLockCubit(
    appLockService: service ?? _service(InMemorySecureValueStore()),
    biometricAuthenticationService:
        biometrics ?? InMemoryBiometricAuthenticationService(),
    screenPrivacy: privacy ?? InMemoryScreenPrivacyService(),
  );
}

AppLockService _service(SecureValueStore store) {
  return AppLockService(
    secureStore: store,
    random: Random(3),
    hashIterations: 4,
  );
}

class _FlakySecureValueStore extends InMemorySecureValueStore {
  bool failing = false;

  @override
  Future<String?> read(String key) {
    if (failing) {
      throw const SecureValueStoreException(
        SecureValueFailureReason.unavailable,
        'unavailable',
      );
    }
    return super.read(key);
  }
}
