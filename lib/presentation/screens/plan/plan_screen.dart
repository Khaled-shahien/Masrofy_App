import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../budgets/budgets_screen.dart';
import 'bills_tab.dart';
import 'debts_tab.dart';
import 'goals_tab.dart';

/// Planning hub: budgets, bills, goals and debts in one tab so the main
/// navigation stays at five destinations (PHASE_03_ARCHITECTURE).
class PlanScreen extends StatelessWidget {
  const PlanScreen({this.initialIndex = 0, super.key});

  final int initialIndex;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 4,
      initialIndex: initialIndex,
      child: Column(
        children: [
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: l10n.planBudgets),
              Tab(text: l10n.planBills),
              Tab(text: l10n.planGoals),
              Tab(text: l10n.planDebts),
            ],
          ),
          const Expanded(
            child: TabBarView(
              children: [BudgetsScreen(), BillsTab(), GoalsTab(), DebtsTab()],
            ),
          ),
        ],
      ),
    );
  }
}
