import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/feedback/app_feedback.dart';
import '../../core/security/app_lock_service.dart';
import '../../core/security/biometric_authentication_service.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../cubits/security/app_lock_cubit.dart';
import '../cubits/security/app_lock_state.dart';
import '../widgets/feedback/app_snack.dart';
import 'pin_input.dart';

/// PIN and biometric unlock, with a live countdown while locked out.
class AppLockScreen extends StatefulWidget {
  const AppLockScreen({required this.state, super.key});

  final AppLockState state;

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final TextEditingController _pinController = TextEditingController();
  Timer? _lockoutTicker;

  @override
  void initState() {
    super.initState();
    _syncLockoutTicker();
  }

  @override
  void didUpdateWidget(AppLockScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncLockoutTicker();
  }

  @override
  void dispose() {
    _lockoutTicker?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  Duration get _lockoutLeft {
    final until = widget.state.lockStatus.lockoutUntil;
    if (until == null) {
      return Duration.zero;
    }
    final left = until.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  /// Rebuilds once a second during a lockout and unlocks the field when it
  /// ends; without it the field stayed disabled until the app was reopened.
  void _syncLockoutTicker() {
    if (_lockoutLeft == Duration.zero) {
      _lockoutTicker?.cancel();
      _lockoutTicker = null;
      return;
    }
    _lockoutTicker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (_lockoutLeft == Duration.zero) {
        _lockoutTicker?.cancel();
        _lockoutTicker = null;
        // The service decides from the boot clock; ask it again.
        unawaited(context.read<AppLockCubit>().refreshLockout());
      }
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final state = widget.state;
    final lockoutLeft = _lockoutLeft;
    final isLockedOut = lockoutLeft > Duration.zero;
    final isVerifying = state.viewStatus == AppLockViewStatus.verifying;
    final canSubmit = !isLockedOut && !isVerifying;
    final message = isLockedOut
        ? l10n.appLockLockedOutCountdown(_formatCountdown(lockoutLeft))
        : switch (state.errorMessage) {
            null => null,
            AppLockCubit.unavailableError => l10n.appLockUnavailableMessage,
            _ => l10n.appLockIncorrectPin,
          };

    // The gate sits above the app's Navigator, so this screen brings its own
    // overlay (text selection handles, tooltips) and focus scope.
    return Overlay.wrap(
      child: FocusScope(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Icon(
                                  Icons.lock_outline,
                                  size: AppIconSizes.empty,
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Semantics(
                            container: true,
                            header: true,
                            child: Text(
                              l10n.appLockUnlockTitle,
                              style: Theme.of(context).textTheme.headlineSmall,
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Semantics(
                            container: true,
                            child: Text(
                              l10n.appLockUnlockBody,
                              style: Theme.of(context).textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          TextField(
                            key: const ValueKey('app-lock-pin-field'),
                            controller: _pinController,
                            enabled: !isLockedOut,
                            autofocus: true,
                            obscureText: true,
                            textDirection: TextDirection.ltr,
                            keyboardType: TextInputType.number,
                            inputFormatters: pinInputFormatters,
                            decoration: InputDecoration(
                              labelText: l10n.appLockPinLabel,
                              prefixIcon: const Icon(Icons.pin_outlined),
                            ),
                            onSubmitted: (_) =>
                                canSubmit ? _unlock(context) : null,
                          ),
                          if (message != null)
                            Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.sm,
                              ),
                              child: Semantics(
                                // Announced once, not on every tick.
                                liveRegion: !isLockedOut,
                                child: Text(
                                  message,
                                  key: const ValueKey('app-lock-message'),
                                  style: TextStyle(color: colorScheme.error),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          const SizedBox(height: AppSpacing.md),
                          if (state.canUseBiometrics) ...[
                            OutlinedButton.icon(
                              key: const ValueKey('app-lock-biometric-button'),
                              onPressed: canSubmit
                                  ? () => _unlockWithBiometrics(context)
                                  : null,
                              icon: const Icon(Icons.fingerprint),
                              label: Text(l10n.appLockBiometricUnlockAction),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          FilledButton.icon(
                            key: const ValueKey('app-lock-unlock-button'),
                            onPressed: canSubmit
                                ? () => _unlock(context)
                                : null,
                            icon: isVerifying
                                ? const SizedBox.square(
                                    dimension: AppIconSizes.sm,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.lock_open_outlined),
                            label: Text(l10n.appLockUnlockAction),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _unlock(BuildContext context) async {
    final pin = _pinController.text.trim();
    if (pin.isEmpty) {
      return;
    }
    final result = await context.read<AppLockCubit>().unlock(pin);
    if (!mounted) {
      return;
    }
    if (result.outcome != PinVerificationOutcome.success) {
      AppFeedback.instance.play(FeedbackCue.error);
      _pinController.clear();
    }
  }

  Future<void> _unlockWithBiometrics(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<AppLockCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await cubit.unlockWithBiometrics(
      localizedReason: l10n.appLockBiometricReason,
    );
    if (!mounted ||
        outcome == BiometricAuthenticationOutcome.success ||
        outcome == BiometricAuthenticationOutcome.cancelled) {
      return;
    }
    showAppSnackOn(
      messenger,
      l10n,
      l10n.appLockBiometricUnavailable,
      cue: FeedbackCue.error,
    );
  }
}

/// `m:ss`, rounded up so it never shows 0:00 while still locked.
String _formatCountdown(Duration left) {
  final seconds = (left.inMilliseconds / 1000).ceil();
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
