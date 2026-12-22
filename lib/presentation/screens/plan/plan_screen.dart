import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../budgets/budgets_screen.dart';
import 'bills_tab.dart';
import 'debts_tab.dart';
import 'goals_tab.dart';

/// Planning hub: budgets, bills, goals and debts in one tab so the main
/// navigation stays at five destinations (PHASE_03_ARCHITECTURE).
class PlanScreen extends StatefulWidget {
  const PlanScreen({this.initialIndex = 0, this.onTabChanged, super.key});

  /// The tab asked for by the route. The screen stays alive between visits,
  /// so a new value moves to that tab too.
  final int initialIndex;

  /// Lets the route follow the visible tab; without it, asking twice for the
  /// same tab would look unchanged and be ignored.
  final ValueChanged<int>? onTabChanged;

  static const tabCount = 4;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _controller;
  late int _reported = _requested;

  int get _requested => widget.initialIndex.clamp(0, PlanScreen.tabCount - 1);

  @override
  void initState() {
    super.initState();
    _controller = TabController(
      length: PlanScreen.tabCount,
      initialIndex: _requested,
      vsync: this,
    )..addListener(_onTabMoved);
  }

  @override
  void didUpdateWidget(PlanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialIndex != oldWidget.initialIndex &&
        _controller.index != _requested) {
      _reported = _requested;
      _controller.animateTo(_requested);
    }
  }

  void _onTabMoved() {
    if (_controller.indexIsChanging || _controller.index == _reported) {
      return;
    }
    _reported = _controller.index;
    widget.onTabChanged?.call(_reported);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        TabBar(
          controller: _controller,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(text: l10n.planBudgets),
            Tab(text: l10n.planBills),
            Tab(text: l10n.planGoals),
            Tab(text: l10n.planDebts),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _controller,
            children: const [
              BudgetsScreen(),
              BillsTab(),
              GoalsTab(),
              DebtsTab(),
            ],
          ),
        ),
      ],
    );
  }
}
