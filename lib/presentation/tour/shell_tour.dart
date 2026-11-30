import 'package:flutter/material.dart';

import '../../di/service_locator.dart';
import '../../l10n/generated/app_localizations.dart';
import 'guided_tour.dart';
import 'guided_tour_controller.dart';

/// Anchors for the main-screen tour. One shell exists at a time.
abstract final class ShellTourKeys {
  static final add = GlobalKey(debugLabel: 'tour-add');
  static final settings = GlobalKey(debugLabel: 'tour-settings');
  static final rail = GlobalKey(debugLabel: 'tour-rail');

  /// Home, Activity, Accounts, Plan, Reports (bottom bar order).
  static final tabs = List.generate(
    5,
    (i) => GlobalKey(debugLabel: 'tour-tab-$i'),
  );
}

List<GuidedTourStep> shellTourSteps(AppLocalizations l10n) => [
  GuidedTourStep(
    icon: Icons.waving_hand_outlined,
    title: l10n.tourWelcomeTitle,
    body: l10n.tourWelcomeBody,
  ),
  GuidedTourStep(
    target: ShellTourKeys.add,
    icon: Icons.add_circle_outline,
    title: l10n.tourAddTitle,
    body: l10n.tourAddBody,
  ),
  for (final (index, title, body, icon) in [
    (0, l10n.tourHomeTitle, l10n.tourHomeBody, Icons.home_outlined),
    (1, l10n.tourActivityTitle, l10n.tourActivityBody, Icons.receipt_long),
    (
      2,
      l10n.tourAccountsTitle,
      l10n.tourAccountsBody,
      Icons.account_balance_wallet_outlined,
    ),
    (3, l10n.tourPlanTitle, l10n.tourPlanBody, Icons.event_note_outlined),
    (4, l10n.tourReportsTitle, l10n.tourReportsBody, Icons.pie_chart_outline),
  ])
    GuidedTourStep(
      target: ShellTourKeys.tabs[index],
      fallbackTarget: ShellTourKeys.rail,
      icon: icon,
      title: title,
      body: body,
    ),
  GuidedTourStep(
    target: ShellTourKeys.settings,
    icon: Icons.settings_outlined,
    title: l10n.tourSettingsTitle,
    body: l10n.tourSettingsBody,
  ),
  GuidedTourStep(
    icon: Icons.check_circle_outline,
    title: l10n.tourDoneTitle,
    body: l10n.tourDoneBody,
  ),
];

/// Starts the tour over [child] the first time the main screen shows, and
/// again when Settings asks for a replay.
class GuidedTourLauncher extends StatefulWidget {
  const GuidedTourLauncher({required this.child, super.key});

  final Widget child;

  @override
  State<GuidedTourLauncher> createState() => _GuidedTourLauncherState();
}

class _GuidedTourLauncherState extends State<GuidedTourLauncher> {
  GuidedTourController? _controller;

  @override
  void initState() {
    super.initState();
    if (serviceLocator.isRegistered<GuidedTourController>()) {
      _controller = serviceLocator<GuidedTourController>()
        ..addListener(_maybeStart);
      _maybeStart();
    }
  }

  void _maybeStart() {
    final controller = _controller;
    if (controller == null || !controller.shouldStart) {
      return;
    }
    controller.started();
    // After layout, so every highlighted control has a position.
    WidgetsBinding.instance.addPostFrameCallback((_) => _whenOnTop(_run));
  }

  /// Runs [action] once nothing covers the main screen (a replay is asked
  /// from Settings, which is closing at that moment).
  void _whenOnTop(VoidCallback action) {
    final route = mounted ? ModalRoute.of(context) : null;
    if (route == null || route.isCurrent) {
      action();
      return;
    }
    final animation = route.secondaryAnimation;
    if (animation == null) {
      action();
      return;
    }
    void listener(AnimationStatus status) {
      if (status == AnimationStatus.dismissed) {
        animation.removeStatusListener(listener);
        WidgetsBinding.instance.addPostFrameCallback((_) => action());
      }
    }

    animation.addStatusListener(listener);
  }

  Future<void> _run() async {
    final controller = _controller!;
    if (mounted) {
      await showGuidedTour(
        context,
        shellTourSteps(AppLocalizations.of(context)),
      );
    }
    await controller.finished();
  }

  @override
  void dispose() {
    _controller?.removeListener(_maybeStart);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
