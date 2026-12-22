import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/security/app_lock_service.dart';
import '../../../core/security/biometric_authentication_service.dart';
import '../../../core/security/screen_privacy_service.dart';
import 'app_lock_state.dart';

class AppLockCubit extends Cubit<AppLockState> {
  AppLockCubit({
    required this._appLockService,
    required BiometricAuthenticationService biometricAuthenticationService,
    this._lifecyclePolicy = const AppLockLifecyclePolicy(),
    ScreenPrivacyService screenPrivacy =
        const MethodChannelScreenPrivacyService(),
    DateTime Function()? now,
  }) : _biometricAuthenticationService = biometricAuthenticationService,
       _screenPrivacy = screenPrivacy,
       _now = now ?? DateTime.now,
       super(const AppLockState());

  /// Error code emitted when secure storage is unavailable.
  static const unavailableError = 'unavailable';

  final AppLockService _appLockService;
  final BiometricAuthenticationService _biometricAuthenticationService;
  final AppLockLifecyclePolicy _lifecyclePolicy;
  final ScreenPrivacyService _screenPrivacy;
  final DateTime Function() _now;
  DateTime? _backgroundedAt;

  @override
  void onChange(Change<AppLockState> change) {
    super.onChange(change);
    final wasEnabled = change.currentState.lockStatus.enabled;
    final isEnabled = change.nextState.lockStatus.enabled;
    if (wasEnabled != isEnabled) {
      // Hide the window from recents/screenshots only while app lock is on
      // (DECISIONS D-010). Best effort; failures are handled in the service.
      unawaited(_screenPrivacy.setSecure(isEnabled));
    }
  }

  /// Loads the lock configuration. Fails closed: if secure storage cannot be
  /// read, the app stays covered and offers a retry.
  Future<void> load() async {
    emit(
      state.copyWith(viewStatus: AppLockViewStatus.loading, clearError: true),
    );
    try {
      final status = await _appLockService.loadStatus(now: _now());
      final availability = await _biometricAuthenticationService
          .checkAvailability();
      emit(
        state.copyWith(
          viewStatus: AppLockViewStatus.ready,
          lockStatus: status,
          isLocked: status.enabled,
          biometricAvailability: availability,
          clearError: true,
        ),
      );
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('app-lock', error, stackTrace: stackTrace);
      emit(
        state.copyWith(
          viewStatus: AppLockViewStatus.failure,
          isLocked: true,
          errorMessage: unavailableError,
        ),
      );
    }
  }

  Future<void> reload({bool keepUnlocked = true}) async {
    final status = await _appLockService.loadStatus(now: _now());
    final availability = await _biometricAuthenticationService
        .checkAvailability();
    emit(
      state.copyWith(
        viewStatus: AppLockViewStatus.ready,
        lockStatus: status,
        isLocked: status.enabled && (!keepUnlocked || state.isLocked),
        biometricAvailability: availability,
        clearError: true,
      ),
    );
  }

  Future<void> setupPin(String pin) async {
    await _appLockService.setupPin(pin);
    final status = await _appLockService.loadStatus(now: _now());
    final availability = await _biometricAuthenticationService
        .checkAvailability();
    emit(
      state.copyWith(
        viewStatus: AppLockViewStatus.ready,
        lockStatus: status,
        isLocked: false,
        biometricAvailability: availability,
        clearError: true,
      ),
    );
  }

  Future<void> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    await _appLockService.changePin(currentPin: currentPin, newPin: newPin);
    await reload();
  }

  Future<void> disable({required String currentPin}) async {
    await _appLockService.disable(currentPin: currentPin);
    emit(
      state.copyWith(
        viewStatus: AppLockViewStatus.ready,
        lockStatus: const AppLockStatus.disabled(),
        isLocked: false,
        clearError: true,
      ),
    );
  }

  Future<bool> setBiometricEnabled({
    required bool enabled,
    required String currentPin,
  }) async {
    final verification = await _appLockService.verifyPin(
      currentPin,
      now: _now(),
    );
    if (!verification.isSuccess) {
      emit(state.copyWith(errorMessage: verification.outcome.name));
      return false;
    }
    if (enabled) {
      final availability = await _biometricAuthenticationService
          .checkAvailability();
      if (!availability.isAvailable) {
        emit(
          state.copyWith(
            biometricAvailability: availability,
            errorMessage: availability.reason.name,
          ),
        );
        return false;
      }
      await _appLockService.setBiometricEnabled(true);
    } else {
      await _appLockService.setBiometricEnabled(false);
    }
    await reload();
    return true;
  }

  Future<PinVerificationResult> unlock(String pin) async {
    emit(
      state.copyWith(viewStatus: AppLockViewStatus.verifying, clearError: true),
    );
    final PinVerificationResult result;
    final AppLockStatus status;
    try {
      result = await _appLockService.verifyPin(pin, now: _now());
      status = await _appLockService.loadStatus(now: _now());
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('app-lock', error, stackTrace: stackTrace);
      emit(
        state.copyWith(
          viewStatus: AppLockViewStatus.ready,
          isLocked: true,
          errorMessage: unavailableError,
        ),
      );
      return PinVerificationResult(
        outcome: PinVerificationOutcome.unavailable,
        failedAttempts: state.lockStatus.failedAttempts,
      );
    }
    emit(
      state.copyWith(
        viewStatus: AppLockViewStatus.ready,
        lockStatus: status,
        isLocked: !result.isSuccess,
        errorMessage: result.isSuccess ? null : result.outcome.name,
        clearError: result.isSuccess,
      ),
    );
    return result;
  }

  Future<BiometricAuthenticationOutcome> unlockWithBiometrics({
    required String localizedReason,
  }) async {
    if (!state.canUseBiometrics) {
      return BiometricAuthenticationOutcome.notAvailable;
    }
    emit(
      state.copyWith(viewStatus: AppLockViewStatus.verifying, clearError: true),
    );
    final outcome = await _biometricAuthenticationService.authenticate(
      localizedReason: localizedReason,
    );
    final AppLockStatus status;
    try {
      status = await _appLockService.loadStatus(now: _now());
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('app-lock', error, stackTrace: stackTrace);
      emit(
        state.copyWith(
          viewStatus: AppLockViewStatus.ready,
          isLocked: true,
          errorMessage: unavailableError,
        ),
      );
      return BiometricAuthenticationOutcome.failed;
    }
    emit(
      state.copyWith(
        viewStatus: AppLockViewStatus.ready,
        lockStatus: status,
        isLocked: outcome != BiometricAuthenticationOutcome.success,
        errorMessage: outcome == BiometricAuthenticationOutcome.success
            ? null
            : outcome.name,
        clearError: outcome == BiometricAuthenticationOutcome.success,
      ),
    );
    return outcome;
  }

  /// Re-reads the lockout after its countdown ended, keeping the app locked.
  Future<void> refreshLockout() async {
    try {
      final status = await _appLockService.loadStatus(now: _now());
      if (!isClosed) {
        emit(state.copyWith(lockStatus: status, clearError: true));
      }
    } on Object catch (error, stackTrace) {
      // The field is usable again anyway; unlocking reports the problem.
      AppLogger.instance.error('app-lock', error, stackTrace: stackTrace);
    }
  }

  void lock() {
    if (!state.lockStatus.enabled) {
      return;
    }
    emit(state.copyWith(isLocked: true, clearError: true));
  }

  /// Records when the app first left the foreground. Returning to the app
  /// runs paused -> hidden -> inactive -> resumed, so later transitions must
  /// not overwrite the timestamp (it would make the elapsed time ~0 and the
  /// privacy timeout would never lock the app).
  void markBackgrounded() {
    _backgroundedAt ??= _now();
  }

  void markResumed() {
    final shouldLock = _lifecyclePolicy.shouldLockOnResume(
      status: state.lockStatus,
      backgroundedAt: _backgroundedAt,
      resumedAt: _now(),
    );
    _backgroundedAt = null;
    if (shouldLock) {
      lock();
    }
  }
}
