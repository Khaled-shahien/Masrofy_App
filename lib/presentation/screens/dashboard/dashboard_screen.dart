import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../di/service_locator.dart';
import '../../../domain/usecases/dashboard/build_dashboard_summary.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routing/app_routes.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/plan/bills_cubit.dart';
import '../../cubits/plan/debts_cubit.dart';
import '../../cubits/transactions/transactions_cubit.dart';
import '../../cubits/transactions/transactions_state.dart';
import '../../widgets/day_change_builder.dart';
import '../../widgets/demo/demo_data_actions.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/load_error_view.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/transactions/show_add_transaction_sheet.dart';
import '../../widgets/transactions/transaction_details_sheet.dart';
import '../../widgets/transactions/transaction_list_tile.dart';
import 'dashboard_budgets_card.dart';
import 'dashboard_insights_card.dart';
import 'dashboard_money_sections.dart';
import 'dashboard_period_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return DayChangeBuilder(
      onDayChanged: (context, _) => context.read<BillsCubit>().refreshDay(),
      builder: (context, today) =>
          BlocBuilder<TransactionsCubit, TransactionsState>(
            builder: (context, state) {
              if (state.status == TransactionsStatus.loading) {
                return const LoadingSkeleton();
              }
              if (state.status == TransactionsStatus.failure &&
                  !state.hasTransactions) {
                return LoadErrorView(
                  title: l10n.transactionsLoadError,
                  onRetry: context.read<TransactionsCubit>().load,
                );
              }
              // Opening balances, debts and bills are worth showing before
              // the first transaction.
              final hasBalance = context.select<AccountsCubit, bool>(
                (cubit) => cubit.state.overview.active.any(
                  (account) => !account.balance.isZero,
                ),
              );
              final hasPlans =
                  context.select<DebtsCubit, bool>(
                    (cubit) => cubit.state.open.isNotEmpty,
                  ) ||
                  context.select<BillsCubit, bool>(
                    (cubit) => cubit.state.upcoming.isNotEmpty,
                  );
              if (!state.hasTransactions && !hasBalance && !hasPlans) {
                return EmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: l10n.dashboardEmptyTitle,
                  body:
                      '${l10n.dashboardEmptyBody}\n${l10n.dashboardStartHint}',
                  action: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FilledButton(
                        onPressed: () => showAddTransactionSheet(context),
                        child: Text(l10n.addTransactionTitle),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      TextButton.icon(
                        key: const ValueKey('demo-load-button'),
                        onPressed: () => loadDemoData(context),
                        icon: const Icon(Icons.science_outlined),
                        label: Text(l10n.demoDataTry),
                      ),
                    ],
                  ),
                );
              }

              final summary = serviceLocator<BuildDashboardSummary>()(
                state.transactions,
              );
              final categoriesById = {
                for (final category in state.categories) category.id: category,
              };
              final recent = state.transactions.take(5).toList(growable: false);

              return LayoutBuilder(
                builder: (context, constraints) {
                  final padding = responsivePagePadding(constraints);
                  return CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          padding.left,
                          AppSpacing.md,
                          padding.right,
                          0,
                        ),
                        // Optional sections bring their own top gap, so a hidden
                        // one leaves no hole.
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const DemoDataBanner(),
                              const DashboardBalanceCard(),
                              const SizedBox(height: AppSpacing.sm),
                              DashboardPeriodCard(summary: summary),
                              // A new day may be a new budget period.
                              DashboardBudgetsCard(key: ValueKey(today)),
                              DashboardInsightsCard(
                                transactions: state.transactions,
                                categoriesById: categoriesById,
                              ),
                              const DashboardUpcomingSection(),
                              const DashboardDebtsCard(),
                            ],
                          ),
                        ),
                      ),
                      if (recent.isNotEmpty)
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            padding.left,
                            AppSpacing.lg,
                            padding.right,
                            AppSpacing.xs,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Semantics(
                                    header: true,
                                    child: Text(
                                      l10n.dashboardRecentTransactionsTitle,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  key: const ValueKey('dashboard-see-activity'),
                                  onPressed: () =>
                                      context.go(AppRoutes.history),
                                  child: Text(l10n.dashboardSeeAll),
                                ),
                              ],
                            ),
                          ),
                        ),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          padding.left,
                          0,
                          padding.right,
                          padding.bottom,
                        ),
                        sliver: SliverList.separated(
                          itemCount: recent.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: AppSpacing.xs),
                          itemBuilder: (context, index) {
                            final transaction = recent[index];
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.xs,
                                ),
                                child: TransactionListTile(
                                  transaction: transaction,
                                  category:
                                      categoriesById[transaction.categoryId],
                                  onTap: () => showTransactionDetails(
                                    context,
                                    transaction,
                                    categoriesById[transaction.categoryId],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
    );
  }
}
