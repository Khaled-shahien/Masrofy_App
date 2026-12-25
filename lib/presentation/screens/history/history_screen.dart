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
import '../../widgets/forms/plan_form_fields.dart';
import '../../widgets/layout/app_segmented_control.dart';
import '../../widgets/layout/grouped_row.dart';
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
          for (final group in groups) ...[
            group,
            for (final (index, transaction) in group.transactions.indexed)
              (
                transaction: transaction,
                isFirst: index == 0,
                isLast: index == group.transactions.length - 1,
              ),
          ],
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
                    AppSpacing.xs,
                    padding.right,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: AppSegmentedControl<ActivityView>(
                      key: const ValueKey('activity-kind-toggle'),
                      segments: [
                        AppSegment(
                          value: ActivityView.list,
                          icon: showIcons ? Icons.receipt_long_outlined : null,
                          label: l10n.activityTransactions,
                        ),
                        AppSegment(
                          value: ActivityView.calendar,
                          icon: showIcons
                              ? Icons.calendar_month_outlined
                              : null,
                          label: l10n.activityCalendar,
                        ),
                        if (hasMovements)
                          AppSegment(
                            value: ActivityView.transfers,
                            icon: showIcons ? Icons.swap_horiz : null,
                            label: l10n.activityTransfers,
                          ),
                      ],
                      selected: view,
                      onChanged: _show,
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
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _ActivitySearch(state: state),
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
                          final _ActivityRow row => GroupedRow(
                            key: ValueKey('activity-${row.transaction.id}'),
                            isFirst: row.isFirst,
                            isLast: row.isLast,
                            child: TransactionListTile(
                              transaction: row.transaction,
                              category:
                                  categoriesById[row.transaction.categoryId],
                              showDate: false,
                              onTap: () => showTransactionDetails(
                                context,
                                row.transaction,
                                categoriesById[row.transaction.categoryId],
                              ),
                              onDelete: () => unawaited(
                                deleteTransactionWithUndo(
                                  context,
                                  row.transaction,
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

typedef _ActivityRow = ({
  FinancialTransaction transaction,
  bool isFirst,
  bool isLast,
});

/// The day and what it added up to.
class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.group});

  final TransactionDayGroup group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final totals = netTotals(group.transactions);
    final net = totals.income - totals.expense;
    final day = group.transactions.first.date;
    final now = DateTime.now();
    final relative = isSameDay(day, now)
        ? l10n.relativeToday
        : isSameDay(day, DateTime(now.year, now.month, now.day - 1))
        ? l10n.relativeYesterday
        : null;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.ml, bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Wrap(
                spacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (relative != null)
                    Text(relative, style: textTheme.titleSmall),
                  Text(
                    group.dayLabel,
                    style: relative == null
                        ? textTheme.titleSmall
                        : textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Semantics(
            label: l10n.dayNetSemantics(formatMoneyIn(context, net)),
            excludeSemantics: true,
            child: MoneyText(net, style: textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
