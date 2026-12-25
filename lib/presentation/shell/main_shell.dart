import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/feedback/app_feedback.dart';
import '../../core/launcher/launcher_quick_add.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../di/service_locator.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../routing/app_routes.dart';
import '../cubits/settings/app_settings_cubit.dart';
import '../cubits/transactions/transactions_cubit.dart';
import '../cubits/transactions/transactions_state.dart';
import '../quick_add/quick_add_requests.dart';
import '../tour/shell_tour.dart';
import '../widgets/feedback/app_snack.dart';
import '../widgets/transactions/add_transaction_sheet.dart';
import '../widgets/transactions/show_add_transaction_sheet.dart';

class MainShell extends StatefulWidget {
  const MainShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  /// Tabs to return to with the system Back button, oldest first. Home is
  /// the root: Back leaves the app only from there.
  final _visited = <int>[];
  var _goingBack = false;

  /// The add button shows only its icon while the user scrolls down, so it
  /// covers less of what they are reading.
  final _addButtonOpen = ValueNotifier(true);

  /// The add sheet is open; a second request must not stack another one.
  var _adding = false;

  final QuickAddRequests? _quickAdd =
      serviceLocator.isRegistered<QuickAddRequests>()
      ? serviceLocator<QuickAddRequests>()
      : null;

  StatefulNavigationShell get navigationShell => widget.navigationShell;

  @override
  void initState() {
    super.initState();
    _quickAdd?.addListener(_takeQuickAdd);
    // A request may have started the app.
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeQuickAdd());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Only once the app is set up, and again when its language changes.
    if (serviceLocator.isRegistered<LauncherQuickAddService>()) {
      final l10n = AppLocalizations.of(context);
      unawaited(
        serviceLocator<LauncherQuickAddService>().setShortcuts({
          LauncherQuickAdd.expense: l10n.shortcutAddExpense,
          LauncherQuickAdd.income: l10n.shortcutAddIncome,
        }),
      );
    }
  }

  void _takeQuickAdd() {
    final mode = _quickAdd?.take();
    if (mode != null && mounted) {
      unawaited(_openAddSheet(mode));
    }
  }

  Future<void> _openAddSheet([
    TransactionEntryMode mode = TransactionEntryMode.expense,
  ]) async {
    if (_adding) {
      return;
    }
    _adding = true;
    try {
      await showAddTransactionSheet(context, mode: mode);
    } finally {
      _adding = false;
    }
  }

  @override
  void dispose() {
    _quickAdd?.removeListener(_takeQuickAdd);
    _addButtonOpen.dispose();
    super.dispose();
  }

  bool _onScroll(UserScrollNotification notification) {
    if (notification.metrics.axis == Axis.vertical) {
      switch (notification.direction) {
        case ScrollDirection.reverse:
          _addButtonOpen.value = false;
        case ScrollDirection.forward:
          _addButtonOpen.value = true;
        case ScrollDirection.idle:
          break;
      }
    }
    return false;
  }

  @override
  void didUpdateWidget(MainShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.navigationShell.currentIndex;
    final current = navigationShell.currentIndex;
    if (current == previous) {
      return;
    }
    // After this frame: the button may be built already.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _addButtonOpen.value = true;
      }
    });
    final goingBack = _goingBack;
    _goingBack = false;
    if (current == 0) {
      _visited.clear();
      return;
    }
    if (goingBack) {
      _visited.remove(current);
      return;
    }
    _visited
      ..remove(current)
      ..remove(previous)
      ..add(previous);
  }

  void _goBranch(int index) {
    AppFeedback.instance.play(FeedbackCue.selection);
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _goBack(bool didPop, Object? _) {
    if (!didPop) {
      _goingBack = true;
      navigationShell.goBranch(_visited.isEmpty ? 0 : _visited.last);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    // Delete runs from list actions without a form to show errors on.
    return BlocListener<TransactionsCubit, TransactionsState>(
      listenWhen: (previous, current) =>
          previous.failure != current.failure &&
          current.failure == TransactionsFailure.delete,
      listener: (context, state) => showAppSnack(
        context,
        l10n.transactionDeleteFailed,
        cue: FeedbackCue.error,
      ),
      // Adapt to the space actually available (split screen, foldables,
      // desktop windows), not to the device size.
      child: PopScope(
        canPop: navigationShell.currentIndex == 0,
        onPopInvokedWithResult: _goBack,
        child: GuidedTourLauncher(
          child: LayoutBuilder(
            builder: (context, constraints) =>
                _buildScaffold(context, l10n, constraints.maxWidth),
          ),
        ),
      ),
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    AppLocalizations l10n,
    double width,
  ) {
    final showNavigationRail = width >= AppBreakpoints.tablet;
    final index = navigationShell.currentIndex;
    final content = NotificationListener<UserScrollNotification>(
      onNotification: _onScroll,
      child: navigationShell,
    );
    return Scaffold(
      appBar: AppBar(
        // The page name lives here, once; Home carries the app's name.
        title: Semantics(
          header: true,
          child: Text(
            index == 0 ? l10n.appName : _destinations(l10n)[index].label,
          ),
        ),
        actions: [
          const _PrivacyRevealButton(),
          KeyedSubtree(
            key: ShellTourKeys.settings,
            child: IconButton(
              key: const ValueKey('shell-settings-button'),
              tooltip: l10n.settingsTooltip,
              onPressed: () => context.push(AppRoutes.settings),
              icon: const Icon(Icons.settings_outlined),
            ),
          ),
        ],
      ),
      body: showNavigationRail
          ? Row(
              children: [
                KeyedSubtree(
                  key: ShellTourKeys.rail,
                  child: _AdaptiveNavigationRail(
                    selectedIndex: navigationShell.currentIndex,
                    onDestinationSelected: _goBranch,
                    extended: width >= AppBreakpoints.desktop,
                  ),
                ),
                Expanded(child: content),
              ],
            )
          : content,
      floatingActionButton: KeyedSubtree(
        key: ShellTourKeys.add,
        child: ValueListenableBuilder(
          valueListenable: _addButtonOpen,
          builder: (context, open, _) => _AddTransactionFab(
            extended: open && width >= 360,
            onPressed: _openAddSheet,
          ),
        ),
      ),
      bottomNavigationBar: showNavigationRail
          ? null
          : NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _goBranch,
              destinations: _navigationDestinations(l10n),
            ),
    );
  }
}

class _PrivacyRevealButton extends StatelessWidget {
  const _PrivacyRevealButton();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return BlocBuilder<AppSettingsCubit, AppSettingsState>(
      buildWhen: (previous, current) =>
          previous.hideFinancialAmounts != current.hideFinancialAmounts ||
          previous.revealFinancialAmounts != current.revealFinancialAmounts,
      builder: (context, settings) {
        if (!settings.hideFinancialAmounts) {
          return const SizedBox.shrink();
        }
        final label = settings.revealFinancialAmounts
            ? l10n.hideAmountsTooltip
            : l10n.showAmountsTooltip;
        return IconButton(
          tooltip: label,
          onPressed: context
              .read<AppSettingsCubit>()
              .toggleFinancialAmountReveal,
          icon: AnimatedSwitcher(
            duration: AppDurations.fast,
            child: Icon(
              settings.revealFinancialAmounts
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              key: ValueKey(settings.revealFinancialAmounts),
            ),
          ),
        );
      },
    );
  }
}

class _AddTransactionFab extends StatefulWidget {
  const _AddTransactionFab({required this.extended, required this.onPressed});

  final bool extended;
  final VoidCallback onPressed;

  @override
  State<_AddTransactionFab> createState() => _AddTransactionFabState();
}

class _AddTransactionFabState extends State<_AddTransactionFab> {
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final button = FloatingActionButton.extended(
      isExtended: widget.extended,
      // The icon alone needs a name; the open button already shows it.
      tooltip: widget.extended ? null : l10n.addTransaction,
      onPressed: widget.onPressed,
      icon: const Icon(Icons.add),
      label: Text(l10n.addTransaction),
    );

    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppDurations.fast,
        curve: AppCurves.standard,
        scale: _pressed ? 0.96 : 1,
        child: button,
      ),
    );
  }
}

class _AdaptiveNavigationRail extends StatelessWidget {
  const _AdaptiveNavigationRail({
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.extended,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final bool extended;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return NavigationRail(
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      extended: extended,
      labelType: extended
          ? NavigationRailLabelType.none
          : NavigationRailLabelType.all,
      minWidth: 76,
      minExtendedWidth: 196,
      destinations: [
        for (final destination in _destinations(l10n))
          NavigationRailDestination(
            icon: Icon(destination.icon),
            selectedIcon: Icon(destination.selectedIcon),
            label: Text(destination.label),
          ),
      ],
    );
  }
}

List<NavigationDestination> _navigationDestinations(AppLocalizations l10n) {
  return [
    for (final (index, destination) in _destinations(l10n).indexed)
      NavigationDestination(
        key: ShellTourKeys.tabs[index],
        icon: Icon(destination.icon),
        selectedIcon: Icon(destination.selectedIcon),
        label: destination.label,
      ),
  ];
}

/// Tab order must match the branches in `AppRouter`.
List<({IconData icon, IconData selectedIcon, String label})> _destinations(
  AppLocalizations l10n,
) {
  return [
    (
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
      label: l10n.dashboardTab,
    ),
    (
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
      label: l10n.historyTab,
    ),
    (
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet,
      label: l10n.accountsTab,
    ),
    (
      icon: Icons.event_note_outlined,
      selectedIcon: Icons.event_note,
      label: l10n.planTab,
    ),
    (
      icon: Icons.pie_chart_outline,
      selectedIcon: Icons.pie_chart,
      label: l10n.reportsTab,
    ),
  ];
}
