import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/entities/transaction_filter.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/usecases/transactions/net_totals.dart';
import '../../../domain/value_objects/calendar_week.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/transactions/transactions_cubit.dart';
import '../../cubits/transactions/transactions_state.dart';
import '../../models/date_presets.dart';
import '../../models/transaction_day_group.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/categories/category_localization.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/load_error_view.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/money_text.dart';
import '../../widgets/transactions/transaction_details_sheet.dart';
import '../../widgets/transactions/transaction_formatters.dart';
import '../../widgets/transactions/transaction_list_tile.dart';
import 'activity_calendar.dart';
import 'movements_list.dart';

part 'history_filters.dart';

/// The ways to look at recorded activity.
enum ActivityView { list, calendar, transfers }

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    this.initialView = ActivityView.list,
    this.onViewChanged,
    super.key,
  });

  /// The view asked for by the route. The screen stays alive between visits,
  /// so a new value switches to that view too.
  final ActivityView initialView;

  /// Lets the route follow the visible view; without it, a link to the list
  /// would look unchanged while the calendar is open, and be ignored.
  final ValueChanged<ActivityView>? onViewChanged;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late ActivityView _view = widget.initialView;

  @override
  void didUpdateWidget(HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialView != oldWidget.initialView) {
      _view = widget.initialView;
    }
  }

  void _show(ActivityView view) {
    setState(() => _view = view);
    widget.onViewChanged?.call(view);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasMovements = context.select<AccountsCubit, bool>(
      (cubit) => cubit.state.movements.isNotEmpty,
    );

    return BlocBuilder<TransactionsCubit, TransactionsState>(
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
        if (!state.hasTransactions && !hasMovements) {
          return EmptyState(
            icon: Icons.receipt_long_outlined,
            title: l10n.historyEmptyTitle,
            body: '${l10n.historyEmptyBody}\n${l10n.historyStartHint}',
          );
        }

        // Transfers disappear when the last movement is deleted.
        final view = _view == ActivityView.transfers && !hasMovements
            ? ActivityView.list
            : _view;
        final categoriesById = {
          for (final category in state.categories) category.id: category,
        };
        final transactions = state.filteredTransactions;
        final groups = groupTransactionsByDay(
          transactions,
          localeName: l10n.localeName,
        );
        // One lazy list: a sliver per day made years of history expensive to
        // lay out.
        final rows = <Object>[
          for (final group in groups) ...[group, ...group.transactions],
        ];

        return LayoutBuilder(
          builder: (context, constraints) {
            final padding = responsivePagePadding(constraints);
            // Three segments with icons leave a phone no room for the words.
            final showIcons = !hasMovements || constraints.maxWidth >= 480;
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    padding.left,
                    AppSpacing.md,
                    padding.right,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      l10n.historyTitle,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    padding.left,
                    0,
                    padding.right,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: SegmentedButton<ActivityView>(
                      key: const ValueKey('activity-kind-toggle'),
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: ActivityView.list,
                          icon: showIcons
                              ? const Icon(Icons.receipt_long_outlined)
                              : null,
                          label: _SegmentLabel(l10n.activityTransactions),
                        ),
                        ButtonSegment(
                          value: ActivityView.calendar,
                          icon: showIcons
                              ? const Icon(Icons.calendar_month_outlined)
                              : null,
                          label: _SegmentLabel(l10n.activityCalendar),
                        ),
                        if (hasMovements)
                          ButtonSegment(
                            value: ActivityView.transfers,
                            icon: showIcons
                                ? const Icon(Icons.swap_horiz)
                                : null,
                            label: _SegmentLabel(l10n.activityTransfers),
                          ),
                      ],
                      selected: {view},
                      onSelectionChanged: (selection) => _show(selection.first),
                    ),
                  ),
                ),
                if (view == ActivityView.calendar)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      padding.left,
                      0,
                      padding.right,
                      padding.bottom,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: ActivityCalendar(
                        transactions: state.transactions,
                        categoriesById: categoriesById,
                        onTransactionTap: (transaction) =>
                            showTransactionDetails(
                              context,
                              transaction,
                              categoriesById[transaction.categoryId],
                            ),
                      ),
                    ),
                  )
                else if (view == ActivityView.transfers)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      padding.left,
                      0,
                      padding.right,
                      padding.bottom,
                    ),
                    sliver: const SliverToBoxAdapter(child: MovementsList()),
                  )
                else ...[
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      padding.left,
                      0,
                      padding.right,
                      AppSpacing.sm,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _TransactionFilters(state: state),
                    ),
                  ),
                  if (transactions.isEmpty)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        padding.left,
                        AppSpacing.lg,
                        padding.right,
                        padding.bottom,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: EmptyState(
                          icon: Icons.manage_search_outlined,
                          title: l10n.transactionNoMatchesTitle,
                          body: l10n.transactionNoMatchesBody,
                        ),
                      ),
                    )
                  else ...[
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: padding.left),
                      sliver: SliverList.builder(
                        itemCount: rows.length,
                        itemBuilder: (context, index) => switch (rows[index]) {
                          final TransactionDayGroup group => _DayHeader(
                            group: group,
                          ),
                          final FinancialTransaction transaction => Padding(
                            key: ValueKey('activity-${transaction.id}'),
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.xs,
                            ),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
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
                                  onDelete: () => unawaited(
                                    deleteTransactionWithUndo(
                                      context,
                                      transaction,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          _ => const SizedBox.shrink(),
                        },
                      ),
                    ),
                    SliverToBoxAdapter(child: SizedBox(height: padding.bottom)),
                  ],
                ],
              ],
            );
          },
        );
      },
    );
  }
}

/// The day and what it added up to.
class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.group});

  final TransactionDayGroup group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final totals = netTotals(group.transactions);
    final net = totals.income - totals.expense;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                group.dayLabel,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Semantics(
            label: l10n.dayNetSemantics(formatMoneyIn(context, net)),
            excludeSemantics: true,
            child: MoneyText(
              net,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// A one-line segment label that shrinks rather than breaking a word.
class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1));
}
