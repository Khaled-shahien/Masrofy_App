import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/branding/brand_assets.dart';
import '../../core/security/app_lock_service.dart';
import '../../core/security/biometric_authentication_service.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../cubits/security/app_lock_cubit.dart';
import '../cubits/security/app_lock_state.dart';
import 'pin_input.dart';

class AppLockGate extends StatefulWidget {
  const AppLockGate({
    required this.child,
    super.key,
  });

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  /// True while the app is not in the foreground; the content is covered so
  /// the OS app-switcher snapshot does not reveal financial data.
  bool _obscured = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cubit = context.read<AppLockCubit>();
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        cubit.markBackgrounded();
        _setObscured(true);
      case AppLifecycleState.resumed:
        cubit.markResumed();
        _setObscured(false);
      case AppLifecycleState.detached:
        break;
    }
  }

  void _setObscured(bool value) {
    if (_obscured != value && mounted) {
      setState(() => _obscured = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppLockCubit, AppLockState>(
      builder: (context, state) {
        if (state.viewStatus == AppLockViewStatus.loading) {
          return const Scaffold(
            body: Center(child: Icon(Icons.lock_outline, size: 48)),
          );
        }
        if (state.viewStatus == AppLockViewStatus.failure) {
          return _AppLockUnavailableScreen(
            onRetry: () => context.read<AppLockCubit>().load(),
          );
        }
        final content = AnimatedSwitcher(
          duration: AppDurations.standard,
          switchInCurve: AppCurves.standard,
          switchOutCurve: AppCurves.standard,
          child: state.isLocked
              ? _AppLockScreen(key: const ValueKey('locked'), state: state)
              : KeyedSubtree(
                  key: const ValueKey('unlocked'),
                  child: widget.child,
                ),
        );
        if (!_obscured || !state.isEnabled) {
          return content;
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(child: content),
            const _PrivacyCover(key: ValueKey('app-privacy-cover')),
          ],
        );
      },
    );
  }
}

class _PrivacyCover extends StatelessWidget {
  const _PrivacyCover({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: l10n.appLockPrivacyCoverLabel,
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: Center(
          child: Image.asset(
            BrandAssets.primaryLogo,
            height: 120,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

class _AppLockUnavailableScreen extends StatelessWidget {
  const _AppLockUnavailableScreen({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 48),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.appLockUnavailableMessage,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  key: const ValueKey('app-lock-retry-button'),
                  onPressed: onRetry,
                  child: Text(l10n.commonRetry),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppLockScreen extends StatefulWidget {
  const _AppLockScreen({required this.state, super.key});

  final AppLockState state;

  @override
  State<_AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<_AppLockScreen> {
  final TextEditingController _pinController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final state = widget.state;
    final now = DateTime.now();
    final isLockedOut = state.lockStatus.isLockedOut(now);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: AppRadii.pill,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Icon(
                          Icons.lock_outline,
                          size: 52,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.appLockUnlockTitle,
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.appLockUnlockBody,
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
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
                      onSubmitted: (_) => _unlock(context),
                    ),
                    AnimatedSwitcher(
                      duration: AppDurations.fast,
                      child: state.errorMessage != null || isLockedOut
                          ? Padding(
                              key: ValueKey(isLockedOut),
                              padding: const EdgeInsets.only(
                                top: AppSpacing.sm,
                              ),
                              child: Text(
                                isLockedOut
                                    ? l10n.appLockLockedOutMessage
                                    : state.errorMessage ==
                                          AppLockCubit.unavailableError
                                    ? l10n.appLockUnavailableMessage
                                    : l10n.appLockIncorrectPin,
                                style: TextStyle(color: colorScheme.error),
                                textAlign: TextAlign.center,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (state.canUseBiometrics) ...[
                      OutlinedButton.icon(
                        key: const ValueKey('app-lock-biometric-button'),
                        onPressed: isLockedOut
                            ? null
                            : () => _unlockWithBiometrics(context),
                        icon: const Icon(Icons.fingerprint),
                        label: Text(l10n.appLockBiometricUnlockAction),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    FilledButton.icon(
                      key: const ValueKey('app-lock-unlock-button'),
                      onPressed: isLockedOut ? null : () => _unlock(context),
                      icon: const Icon(Icons.lock_open_outlined),
                      label: Text(l10n.appLockUnlockAction),
                    ),
                  ],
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
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(l10n.appLockBiometricUnavailable)),
      );
  }
}
