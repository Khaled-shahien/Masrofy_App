import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:equatable/equatable.dart';

import '../text/numeral_normalizer.dart';

import 'secure_value_store.dart';

enum AppLockFailureReason { validation, invalidPin, lockedOut, disabled }

class AppLockException implements Exception {
  const AppLockException(this.reason, this.message);

  final AppLockFailureReason reason;
  final String message;

  @override
  String toString() => 'AppLockException($reason): $message';
}

class AppLockStatus extends Equatable {
  const AppLockStatus({
    required this.enabled,
    required this.biometricEnabled,
    required this.privacyTimeout,
    required this.failedAttempts,
    this.lockoutUntil,
  });

  const AppLockStatus.disabled()
    : enabled = false,
      biometricEnabled = false,
      privacyTimeout = AppLockService.defaultPrivacyTimeout,
      failedAttempts = 0,
      lockoutUntil = null;

  final bool enabled;
  final bool biometricEnabled;
  final Duration privacyTimeout;
  final int failedAttempts;
  final DateTime? lockoutUntil;

  bool isLockedOut(DateTime now) {
    final until = lockoutUntil;
    return until != null && now.isBefore(until);
  }

  @override
  List<Object?> get props => [
    enabled,
    biometricEnabled,
    privacyTimeout,
    failedAttempts,
    lockoutUntil,
  ];
}

enum PinVerificationOutcome {
  success,
  invalidPin,
  lockedOut,
  disabled,

  /// Secure storage could not be read or written; the app stays locked.
  unavailable,
}

class PinVerificationResult extends Equatable {
  const PinVerificationResult({
    required this.outcome,
    required this.failedAttempts,
    this.lockoutUntil,
  });

  final PinVerificationOutcome outcome;
  final int failedAttempts;
  final DateTime? lockoutUntil;

  bool get isSuccess => outcome == PinVerificationOutcome.success;

  @override
  List<Object?> get props => [outcome, failedAttempts, lockoutUntil];
}

class AppLockLifecyclePolicy {
  const AppLockLifecyclePolicy();

  bool shouldLockOnResume({
    required AppLockStatus status,
    required DateTime? backgroundedAt,
    required DateTime resumedAt,
  }) {
    if (!status.enabled || backgroundedAt == null) {
      return false;
    }
    final elapsed = resumedAt.difference(backgroundedAt);
    return !elapsed.isNegative && elapsed >= status.privacyTimeout;
  }
}

class AppLockService {
  AppLockService({
    required this._secureStore,
    Random? random,
    this._hashIterations = 12000,
    this._lockoutThreshold = 5,
    Duration? Function()? bootClock,
  }) : _random = random ?? Random.secure(),
       _bootClock = bootClock;

  /// Lockout length after the 1st, 2nd, 3rd and later groups of
  /// [_lockoutThreshold] consecutive failures (DECISIONS D-012).
  static const lockoutSchedule = <Duration>[
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 30),
    Duration(minutes: 60),
  ];

  static const defaultPrivacyTimeout = Duration(seconds: 30);

  static const _saltKey = 'masrofy_app_lock_salt_v1';
  static const _hashKey = 'masrofy_app_lock_hash_v1';
  static const _biometricEnabledKey = 'masrofy_app_lock_biometric_v1';
  static const _privacyTimeoutKey = 'masrofy_app_lock_timeout_seconds_v1';
  static const _failedAttemptsKey = 'masrofy_app_lock_failed_attempts_v1';
  static const _lockoutUntilKey = 'masrofy_app_lock_lockout_until_v1';

  /// Boot-clock reading (microseconds) when the current lockout began.
  static const _lockoutStartedKey = 'masrofy_app_lock_lockout_boot_us_v1';

  final SecureValueStore _secureStore;
  final Random _random;
  final int _hashIterations;

  /// Time since boot, which the user cannot set (see `boot_clock.dart`).
  /// When it is available a lockout ends only after its full length has
  /// passed on this clock, so moving the date or time forward does not
  /// shorten it; a reboot restarts the count. Without it (web, or not
  /// injected) the wall clock decides, as before.
  final Duration? Function()? _bootClock;
  final int _lockoutThreshold;

  Future<AppLockStatus> loadStatus({DateTime? now}) async {
    final hash = await _secureStore.read(_hashKey);
    if (hash == null || hash.isEmpty) {
      return const AppLockStatus.disabled();
    }
    final currentTime = now ?? DateTime.now();
    final failedAttempts =
        int.tryParse(await _secureStore.read(_failedAttemptsKey) ?? '') ?? 0;
    var lockoutUntil = _parseDate(await _secureStore.read(_lockoutUntilKey));
    if (lockoutUntil != null) {
      final remaining = await _bootClockRemaining(failedAttempts);
      if (remaining != null) {
        // Reported against this call's wall time for display only; the
        // boot clock decides when the lockout is over.
        lockoutUntil = remaining > Duration.zero
            ? currentTime.add(remaining)
            : null;
      } else if (!currentTime.isBefore(lockoutUntil)) {
        lockoutUntil = null;
      }
      if (lockoutUntil == null) {
        // The failure count is kept so repeated lockouts escalate; it
        // resets only after a successful unlock.
        await _clearLockout();
      }
    }

    return AppLockStatus(
      enabled: true,
      biometricEnabled:
          (await _secureStore.read(_biometricEnabledKey)) == 'true',
      privacyTimeout: _readPrivacyTimeout(
        await _secureStore.read(_privacyTimeoutKey),
      ),
      failedAttempts: failedAttempts,
      lockoutUntil: lockoutUntil,
    );
  }

  Future<void> setupPin(String rawPin) async {
    final pin = normalizePin(rawPin);
    _validatePin(pin);
    final salt = _generateSalt();
    await _secureStore.write(_saltKey, salt);
    await _secureStore.write(_hashKey, _hashPin(pin: pin, salt: salt));
    await _secureStore.write(
      _privacyTimeoutKey,
      defaultPrivacyTimeout.inSeconds.toString(),
    );
    await _resetFailures();
  }

  Future<PinVerificationResult> verifyPin(
    String rawPin, {
    DateTime? now,
  }) async {
    final pin = normalizePin(rawPin);
    final currentTime = now ?? DateTime.now();
    final status = await loadStatus(now: currentTime);
    if (!status.enabled) {
      return const PinVerificationResult(
        outcome: PinVerificationOutcome.disabled,
        failedAttempts: 0,
      );
    }
    if (status.isLockedOut(currentTime)) {
      return PinVerificationResult(
        outcome: PinVerificationOutcome.lockedOut,
        failedAttempts: status.failedAttempts,
        lockoutUntil: status.lockoutUntil,
      );
    }

    final salt = await _secureStore.read(_saltKey);
    final storedHash = await _secureStore.read(_hashKey);
    if (salt == null || storedHash == null) {
      throw const AppLockException(
        AppLockFailureReason.disabled,
        'App lock is not configured.',
      );
    }

    if (_constantTimeEquals(_hashPin(pin: pin, salt: salt), storedHash)) {
      await _resetFailures();
      return const PinVerificationResult(
        outcome: PinVerificationOutcome.success,
        failedAttempts: 0,
      );
    }

    final failedAttempts = status.failedAttempts + 1;
    await _secureStore.write(_failedAttemptsKey, failedAttempts.toString());
    if (failedAttempts % _lockoutThreshold == 0) {
      final lockoutUntil = currentTime.add(lockoutDurationFor(failedAttempts));
      final bootNow = _readBootClock();
      if (bootNow != null) {
        await _secureStore.write(
          _lockoutStartedKey,
          bootNow.inMicroseconds.toString(),
        );
      } else {
        await _secureStore.delete(_lockoutStartedKey);
      }
      await _secureStore.write(
        _lockoutUntilKey,
        lockoutUntil.toIso8601String(),
      );
      return PinVerificationResult(
        outcome: PinVerificationOutcome.lockedOut,
        failedAttempts: failedAttempts,
        lockoutUntil: lockoutUntil,
      );
    }

    return PinVerificationResult(
      outcome: PinVerificationOutcome.invalidPin,
      failedAttempts: failedAttempts,
    );
  }

  Future<void> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    final result = await verifyPin(currentPin);
    if (!result.isSuccess) {
      throw const AppLockException(
        AppLockFailureReason.invalidPin,
        'Current PIN verification failed.',
      );
    }
    await setupPin(newPin);
  }

  Future<void> disable({required String currentPin}) async {
    final result = await verifyPin(currentPin);
    if (!result.isSuccess) {
      throw const AppLockException(
        AppLockFailureReason.invalidPin,
        'Current PIN verification failed.',
      );
    }
    await _secureStore.delete(_saltKey);
    await _secureStore.delete(_hashKey);
    await _secureStore.delete(_biometricEnabledKey);
    await _secureStore.delete(_failedAttemptsKey);
    await _clearLockout();
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final status = await loadStatus();
    if (!status.enabled) {
      throw const AppLockException(
        AppLockFailureReason.disabled,
        'Set a PIN before enabling biometric unlock.',
      );
    }
    await _secureStore.write(_biometricEnabledKey, enabled.toString());
  }

  Future<void> setPrivacyTimeout(Duration timeout) async {
    if (timeout < const Duration(seconds: 5)) {
      throw const AppLockException(
        AppLockFailureReason.validation,
        'Privacy timeout is too short.',
      );
    }
    await _secureStore.write(
      _privacyTimeoutKey,
      timeout.inSeconds.toString(),
    );
  }

  /// Lockout applied after [failedAttempts] consecutive failures.
  Duration lockoutDurationFor(int failedAttempts) {
    final group = failedAttempts ~/ _lockoutThreshold;
    final index = (group - 1).clamp(0, lockoutSchedule.length - 1);
    return lockoutSchedule[index];
  }

  /// Normalizes Arabic-Indic digits and stray whitespace so the same PIN
  /// verifies regardless of the keyboard used (AUDIT H-4).
  static String normalizePin(String pin) => normalizeDigits(pin.trim());

  static const minPinLength = 4;
  static const maxPinLength = 8;
  static final _pinPattern = RegExp('^[0-9]{$minPinLength,$maxPinLength}\$');

  /// Whether [rawPin] is 4–8 digits once normalized.
  static bool isValidPin(String rawPin) =>
      _pinPattern.hasMatch(normalizePin(rawPin));

  Future<void> _resetFailures() async {
    await _secureStore.write(_failedAttemptsKey, '0');
    await _clearLockout();
  }

  Future<void> _clearLockout() async {
    await _secureStore.delete(_lockoutUntilKey);
    await _secureStore.delete(_lockoutStartedKey);
  }

  Duration? _readBootClock() {
    try {
      return _bootClock?.call();
    } on Object {
      return null;
    }
  }

  /// Lockout time still to serve, measured on the boot clock, or `null`
  /// when the lockout was not recorded against it or it cannot be read.
  /// After a reboot the clock restarts below the recorded start, so only
  /// the time since boot counts: never more than really passed.
  Future<Duration?> _bootClockRemaining(int failedAttempts) async {
    final started = int.tryParse(
      await _secureStore.read(_lockoutStartedKey) ?? '',
    );
    final bootNow = _readBootClock()?.inMicroseconds;
    if (started == null || bootNow == null) {
      return null;
    }
    final elapsed = Duration(
      microseconds: bootNow >= started ? bootNow - started : bootNow,
    );
    return lockoutDurationFor(failedAttempts) - elapsed;
  }

  String _generateSalt() {
    return base64Encode(
      Uint8List.fromList(List<int>.generate(16, (_) => _random.nextInt(256))),
    );
  }

  String _hashPin({required String pin, required String salt}) {
    var digest = sha256.convert(utf8.encode('$salt:$pin')).bytes;
    final pinBytes = utf8.encode(pin);
    final saltBytes = utf8.encode(salt);
    for (var index = 0; index < _hashIterations; index++) {
      digest = sha256.convert(<int>[
        ...digest,
        ...saltBytes,
        ...pinBytes,
      ]).bytes;
    }
    return base64Encode(digest);
  }

  void _validatePin(String pin) {
    if (!isValidPin(pin)) {
      throw const AppLockException(
        AppLockFailureReason.validation,
        'PIN must be 4 to 8 digits.',
      );
    }
  }

  bool _constantTimeEquals(String left, String right) {
    if (left.length != right.length) {
      return false;
    }
    var difference = 0;
    for (var index = 0; index < left.length; index++) {
      difference |= left.codeUnitAt(index) ^ right.codeUnitAt(index);
    }
    return difference == 0;
  }

  Duration _readPrivacyTimeout(String? value) {
    final seconds = int.tryParse(value ?? '');
    if (seconds == null || seconds < 5) {
      return defaultPrivacyTimeout;
    }
    return Duration(seconds: seconds);
  }

  DateTime? _parseDate(String? value) {
    if (value == null || value.isEmpty) {
      return null;
    }
    return DateTime.tryParse(value);
  }
}
