import 'dart:async';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/report_filter.dart';
import '../../../domain/entities/report_summary.dart';
import '../../../domain/entities/transaction_filter.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routing/app_routes.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/reports/reports_cubit.dart';
import '../../cubits/reports/reports_state.dart';
import '../../cubits/transactions/transactions_cubit.dart';
import '../../data_management/data_management_controller.dart';
import '../../data_management/export_actions.dart';
import '../../data_management/export_labels_l10n.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/categories/category_localization.dart';
import '../../widgets/categories/category_visual_registry.dart';
import '../../widgets/charts/chart_support.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/forms/plan_form_fields.dart';
import '../../widgets/insights/month_review_tile.dart';
import '../../widgets/layout/grouped_row.dart';
import '../../widgets/layout/hero_card.dart';
import '../../widgets/layout/icon_badge.dart';
import '../../widgets/layout/progress_bar.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/money_text.dart';
import '../../widgets/privacy/financial_privacy.dart';
import '../../widgets/transactions/transaction_formatters.dart';

part 'report_charts.dart';
part 'report_filters.dart';
part 'report_summary_cards.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return BlocBuilder<ReportsCubit, ReportsState>(
      builder: (context, state) {
        if (state.status == ReportsStatus.loading && state.report == null) {
          return const LoadingSkeleton();
        }
        if (state.status == ReportsStatus.failure && state.report == null) {
          return EmptyState(
            icon: Icons.query_stats,
            title: localizations.reportsLoadError,
            body: localizations.commonLoadErrorBody,
            action: FilledButton.icon(
              onPressed: context.read<ReportsCubit>().retry,
              icon: const Icon(Icons.refresh),
              label: Text(localizations.commonRetry),
            ),
          );
        }

        final report = state.report;
        if (report == null) {
          return const LoadingSkeleton();
        }

        return _ReportsBody(state: state, report: report);
      },
    );
  }
}

class _ReportsBody extends StatelessWidget {
  const _ReportsBody({required this.state, required this.report});

  final ReportsState state;
  final ReportData report;

  @override
  Widget build(BuildContext context) {
    final categoriesById = {
      for (final category in state.categories) category.id: category,
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = responsivePagePadding(constraints);
        return RefreshIndicator(
          onRefresh: () async => context.read<ReportsCubit>().load(),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                sliver: SliverToBoxAdapter(
                  child: _ReportFilters(
                    filter: state.filter,
                    categories: state.categories,
                    sidePadding: padding.left,
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  padding.left,
                  AppSpacing.sm,
                  padding.right,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: _ReportHero(
                    report: report,
                    categoriesById: categoriesById,
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: padding.left),
                sliver: SliverToBoxAdapter(
                  child: MonthReviewTile(
                    today: DateTime.now(),
                  ),
                ),
              ),
              if (!report.hasTransactions)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    padding.left,
                    AppSpacing.lg,
                    padding.right,
                    padding.bottom,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: EmptyState(
                      icon: Icons.query_stats,
                      title: AppLocalizations.of(context).reportsEmptyTitle,
                      body:
                          '${AppLocalizations.of(context).reportsEmptyBody}\n'
                          '${AppLocalizations.of(context).reportsStartHint}',
                    ),
                  ),
                )
              else ...[
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    padding.left,
                    AppSpacing.sm,
                    padding.right,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _ReportFigures(
                      report: report,
                      categoriesById: categoriesById,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    padding.left,
                    AppSpacing.sm,
                    padding.right,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _ReportCharts(
                      report: report,
                      categoriesById: categoriesById,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    padding.left,
                    AppSpacing.sm,
                    padding.right,
                    padding.bottom,
                  ),
                  sliver: SliverList.builder(
                    itemCount: report.categorySummaries.length,
                    itemBuilder: (context, index) {
                      final summary = report.categorySummaries[index];
                      return GroupedRow(
                        isFirst: index == 0,
                        isLast: index == report.categorySummaries.length - 1,
                        child: _CategoryReportRow(
                          summary: summary,
                          category: categoriesById[summary.categoryId],
                          report: report,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

String _periodLabel(AppLocalizations localizations, ReportPeriodType period) {
  return switch (period) {
    ReportPeriodType.today => localizations.reportsPeriodToday,
    ReportPeriodType.thisWeek => localizations.reportsPeriodThisWeek,
    ReportPeriodType.thisMonth => localizations.reportsPeriodThisMonth,
    ReportPeriodType.previousMonth => localizations.reportsPeriodPreviousMonth,
    ReportPeriodType.custom => localizations.reportsPeriodCustom,
  };
}

String _formatRange(
  AppLocalizations localizations,
  ReportDateRange range,
) {
  final formatter = DateFormat.yMMMd(localizations.localeName);
  final start = formatter.format(range.start);
  final end = formatter.format(
    range.lastDay,
  );
  return localizations.reportsDateRange(start, end);
}

String _categoryName(AppLocalizations localizations, Category? category) {
  return category == null
      ? localizations.unknownCategory
      : localizedCategoryName(localizations, category);
}

Color _categoryColor(BuildContext context, Category? category) {
  return category == null
      ? Theme.of(context).colorScheme.primary
      : Color(category.colorValue);
}
