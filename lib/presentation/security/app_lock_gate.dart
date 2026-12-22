import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/branding/brand_assets.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../cubits/security/app_lock_cubit.dart';
import '../cubits/security/app_lock_state.dart';
import 'app_lock_screen.dart';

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

  /// The content is first built after the first unlock and then kept, so
  /// locking never discards an open form (see [_Concealed]).
  bool _contentBuilt = false;

  bool get _isLocked => context.read<AppLockCubit>().state.isLocked;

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

  // While locked, Back must leave the app, not close a page or form of the
  // hidden content. This observer registers before the router's, so it is
  // asked first.
  @override
  Future<bool> didPopRoute() async {
    if (!_isLocked) {
      return false;
    }
    await SystemNavigator.pop();
    return true;
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) => _isLocked;

  @override
  void handleCommitBackGesture() => unawaited(SystemNavigator.pop());

  void _setObscured(bool value) {
    if (_obscured != value && mounted) {
      setState(() => _obscured = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppLockCubit, AppLockState>(
      builder: (context, state) {
        final Widget? barrier = switch (state.viewStatus) {
          AppLockViewStatus.initial ||
          AppLockViewStatus.loading => const Scaffold(
            key: ValueKey('loading'),
            body: Center(child: Icon(Icons.lock_outline, size: 48)),
          ),
          AppLockViewStatus.failure => _AppLockUnavailableScreen(
            key: const ValueKey('unavailable'),
            onRetry: () => context.read<AppLockCubit>().load(),
          ),
          AppLockViewStatus.ready || AppLockViewStatus.verifying =>
            state.isLocked
                ? AppLockScreen(key: const ValueKey('locked'), state: state)
                : null,
        };
        if (barrier == null) {
          _contentBuilt = true;
        }
        // The children keep their position and keys in every state, so the
        // content is never rebuilt from scratch.
        return Stack(
          fit: StackFit.expand,
          children: [
            if (_contentBuilt)
              _Concealed(
                key: const ValueKey('app-content'),
                concealed: barrier != null,
                excludeSemantics: _obscured && state.isEnabled,
                child: widget.child,
              ),
            AnimatedSwitcher(
              key: const ValueKey('app-lock-barrier'),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : AppDurations.standard,
              // Lock at once; only the reveal fades.
              switchInCurve: const Threshold(0),
              switchOutCurve: AppCurves.standard,
              child: barrier ?? const SizedBox.shrink(key: ValueKey('open')),
            ),
            if (_obscured && state.isEnabled)
              const _PrivacyCover(key: ValueKey('app-privacy-cover')),
          ],
        );
      },
    );
  }
}

/// Keeps [child] alive while hiding it completely: not painted, not
/// focusable, not hit-testable, not readable by screen readers, and with its
/// animations stopped.
///
/// Removing it instead would throw away whatever was being typed when the
/// lock engaged (for example after taking a receipt photo in the camera app).
class _Concealed extends StatelessWidget {
  const _Concealed({
    required this.concealed,
    required this.excludeSemantics,
    required this.child,
    super.key,
  });

  final bool concealed;
  final bool excludeSemantics;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Offstage(
      offstage: concealed,
      child: TickerMode(
        enabled: !concealed,
        child: ExcludeFocus(
          excluding: concealed,
          child: ExcludeSemantics(
            excluding: concealed || excludeSemantics,
            child: child,
          ),
        ),
      ),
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
  const _AppLockUnavailableScreen({required this.onRetry, super.key});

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
