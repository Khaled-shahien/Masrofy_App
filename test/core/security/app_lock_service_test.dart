import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/security/app_lock_service.dart';
import 'package:masrofy/core/security/secure_value_store.dart';

void main() {
  test(
    'app lock is disabled by default and stores no PIN in plain text',
    () async {
      final store = InMemorySecureValueStore();
      final service = _service(store);

      final status = await service.loadStatus();

      expect(status.enabled, isFalse);
      expect(store.debugValues.values.join(' '), isNot(contains('1234')));
    },
  );

  test('sets up and verifies a PIN with a salted hash', () async {
    final store = InMemorySecureValueStore();
    final service = _service(store);

    await service.setupPin('1234');
    final status = await service.loadStatus();
    final result = await service.verifyPin('1234');

    expect(status.enabled, isTrue);
    expect(result.isSuccess, isTrue);
    expect(store.debugValues.values, isNot(contains('1234')));
    expect(store.debugValues.values.join(' '), isNot(contains('1234')));
  });

  test('rejects incorrect PIN and locks out after repeated failures', () async {
    final store = InMemorySecureValueStore();
    final service = _service(store, lockoutThreshold: 3);
    final now = DateTime(2026, 7, 12, 9);
    await service.setupPin('1234');

    expect(
      (await service.verifyPin('0000', now: now)).outcome,
      PinVerificationOutcome.invalidPin,
    );
    expect(
      (await service.verifyPin('1111', now: now)).failedAttempts,
      2,
    );
    final locked = await service.verifyPin('2222', now: now);

    expect(locked.outcome, PinVerificationOutcome.lockedOut);
    expect(locked.lockoutUntil, now.add(const Duration(minutes: 1)));
    expect(
      (await service.verifyPin('1234', now: now)).outcome,
      PinVerificationOutcome.lockedOut,
    );
    expect(
      (await service.verifyPin(
        '1234',
        now: now.add(const Duration(minutes: 3)),
      )).isSuccess,
      isTrue,
    );
  });

  test('lockouts escalate until a successful unlock resets them', () async {
    final service = _service(InMemorySecureValueStore(), lockoutThreshold: 2);
    var now = DateTime(2026, 7, 12, 9);
    await service.setupPin('1234');

    Future<PinVerificationResult> failTwice() async {
      await service.verifyPin('0000', now: now);
      return service.verifyPin('0000', now: now);
    }

    const expected = AppLockService.lockoutSchedule;
    for (var round = 0; round < 5; round++) {
      final result = await failTwice();
      final duration = expected[round.clamp(0, expected.length - 1)];
      expect(result.outcome, PinVerificationOutcome.lockedOut);
      expect(result.lockoutUntil, now.add(duration), reason: 'round $round');
      now = now.add(duration);
    }

    expect((await service.verifyPin('1234', now: now)).isSuccess, isTrue);
    final afterReset = await failTwice();
    expect(afterReset.lockoutUntil, now.add(expected.first));
  });

  test('isValidPin normalizes digits and enforces 4 to 8 digits', () {
    expect(AppLockService.isValidPin('1234'), isTrue);
    expect(AppLockService.isValidPin('١٢٣٤'), isTrue);
    expect(AppLockService.isValidPin('12345678'), isTrue);
    expect(AppLockService.isValidPin('123'), isFalse);
    expect(AppLockService.isValidPin('123456789'), isFalse);
    expect(AppLockService.isValidPin('12a4'), isFalse);
  });

  test('accepts PINs typed with Arabic-Indic digits', () async {
    final service = _service(InMemorySecureValueStore());

    await service.setupPin('١٢٣٤');

    expect((await service.verifyPin('1234')).isSuccess, isTrue);
    expect((await service.verifyPin('۱۲۳۴')).isSuccess, isTrue);
    expect((await service.verifyPin(' ١٢٣٤ ')).isSuccess, isTrue);
    expect(
      (await service.verifyPin('١٢٣٥')).outcome,
      PinVerificationOutcome.invalidPin,
    );
  });

  test(
    'changes and disables PIN only after current PIN verification',
    () async {
      final store = InMemorySecureValueStore();
      final service = _service(store);
      await service.setupPin('1234');

      await expectLater(
        service.changePin(currentPin: '0000', newPin: '5678'),
        throwsA(isA<AppLockException>()),
      );
      await service.changePin(currentPin: '1234', newPin: '5678');

      expect((await service.verifyPin('1234')).isSuccess, isFalse);
      expect((await service.verifyPin('5678')).isSuccess, isTrue);

      await expectLater(
        service.disable(currentPin: '0000'),
        throwsA(isA<AppLockException>()),
      );
      await service.disable(currentPin: '5678');
      expect((await service.loadStatus()).enabled, isFalse);
    },
  );

  test('rejects invalid PIN shape', () async {
    final service = _service(InMemorySecureValueStore());

    await expectLater(
      service.setupPin('12a4'),
      throwsA(
        isA<AppLockException>().having(
          (error) => error.reason,
          'reason',
          AppLockFailureReason.validation,
        ),
      ),
    );
  });

  test('lifecycle policy locks only after the configured timeout', () {
    const policy = AppLockLifecyclePolicy();
    const status = AppLockStatus(
      enabled: true,
      biometricEnabled: false,
      privacyTimeout: Duration(seconds: 30),
      failedAttempts: 0,
    );
    final backgroundedAt = DateTime(2026, 7, 12, 9);

    expect(
      policy.shouldLockOnResume(
        status: status,
        backgroundedAt: backgroundedAt,
        resumedAt: backgroundedAt.add(const Duration(seconds: 10)),
      ),
      isFalse,
    );
    expect(
      policy.shouldLockOnResume(
        status: status,
        backgroundedAt: backgroundedAt,
        resumedAt: backgroundedAt.add(const Duration(seconds: 31)),
      ),
      isTrue,
    );
    expect(
      policy.shouldLockOnResume(
        status: const AppLockStatus.disabled(),
        backgroundedAt: backgroundedAt,
        resumedAt: backgroundedAt.add(const Duration(hours: 1)),
      ),
      isFalse,
    );
  });

  group('lockout on the boot clock', () {
    final now = DateTime(2026, 12, 2, 10);
    var boot = const Duration(hours: 5);
    setUp(() => boot = const Duration(hours: 5));

    Future<(AppLockService, InMemorySecureValueStore)> lockedOut() async {
      final store = InMemorySecureValueStore();
      final service = _service(
        store,
        lockoutThreshold: 2,
        bootClock: () => boot,
      );
      await service.setupPin('1234');
      await service.verifyPin('0000', now: now);
      final locked = await service.verifyPin('0000', now: now);
      expect(locked.outcome, PinVerificationOutcome.lockedOut);
      return (service, store);
    }

    test('moving the date forward does not end a lockout', () async {
      final (service, _) = await lockedOut();
      // A day later on the wall clock, but only 10 s really passed.
      boot += const Duration(seconds: 10);
      final later = now.add(const Duration(days: 1));
      expect(
        (await service.verifyPin('1234', now: later)).outcome,
        PinVerificationOutcome.lockedOut,
      );
      final status = await service.loadStatus(now: later);
      expect(status.lockoutUntil, later.add(const Duration(seconds: 50)));
    });

    test('the lockout ends once its length really passed', () async {
      final (service, store) = await lockedOut();
      // Moving the date back does not extend it either.
      boot += const Duration(minutes: 1);
      final earlier = now.subtract(const Duration(days: 1));
      expect(
        (await service.verifyPin('1234', now: earlier)).isSuccess,
        isTrue,
      );
      expect(store.debugValues.keys.join(' '), isNot(contains('lockout')));
    });

    test('a reboot counts only the time since boot', () async {
      final (service, _) = await lockedOut();
      boot = const Duration(seconds: 20);
      final later = now.add(const Duration(hours: 2));
      expect(
        (await service.verifyPin('1234', now: later)).outcome,
        PinVerificationOutcome.lockedOut,
      );
      boot = const Duration(minutes: 1);
      expect((await service.verifyPin('1234', now: later)).isSuccess, isTrue);
    });

    test('without a boot reading it falls back to the wall clock', () async {
      final service = _service(
        InMemorySecureValueStore(),
        lockoutThreshold: 2,
        bootClock: () => null,
      );
      await service.setupPin('1234');
      await service.verifyPin('0000', now: now);
      await service.verifyPin('0000', now: now);
      expect(
        (await service.verifyPin('1234', now: now)).outcome,
        PinVerificationOutcome.lockedOut,
      );
      final later = now.add(const Duration(minutes: 1));
      expect((await service.verifyPin('1234', now: later)).isSuccess, isTrue);
    });
  });
}

AppLockService _service(
  InMemorySecureValueStore store, {
  int lockoutThreshold = 5,
  Duration? Function()? bootClock,
}) {
  return AppLockService(
    secureStore: store,
    random: Random(7),
    hashIterations: 12,
    lockoutThreshold: lockoutThreshold,
    bootClock: bootClock,
  );
}
