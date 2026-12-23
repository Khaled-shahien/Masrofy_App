import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/usecases/insights/spending_insights.dart';
import '../../../domain/value_objects/calendar_week.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routing/app_routes.dart';
import '../../widgets/categories/category_localization.dart';
import '../../widgets/money_text.dart';

/// Up to three short, factual observations about spending. Hidden when
/// there is nothing worth saying.
class DashboardInsightsCard extends StatelessWidget {
  const DashboardInsightsCard({
    required this.transactions,
    required this.categoriesById,
    this.now,
    super.key,
  });

  final List<FinancialTransaction> transactions;
  final Map<String, Category> categoriesById;
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final insights = buildSpendingInsights(
      transactions: transactions,
      now: (now ?? DateTime.now)(),
      firstWeekday: firstWeekdayForLanguage(l10n.localeName),
    );
    if (insights.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Card(
        key: const ValueKey('dashboard-insights-card'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.lightbulb_outline),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      l10n.insightsTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go(AppRoutes.reports),
                    child: Text(l10n.insightsSeeReports),
                  ),
                ],
              ),
              for (final insight in insights)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: _InsightRow(
                    insight: insight,
                    categoryName: _categoryName(l10n, insight.categoryId),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _categoryName(AppLocalizations l10n, String? id) {
    final category = id == null ? null : categoriesById[id];
    return category == null
        ? l10n.unknownCategory
        : localizedCategoryName(l10n, category);
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({required this.insight, required this.categoryName});

  final SpendingInsight insight;
  final String categoryName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<MasrofyThemeExtension>()!;
    final percent = insight.percent ?? 0;
    // Icon shape carries the direction too, not only its colour.
    final (icon, color, text) = switch (insight.kind) {
      InsightKind.categoryUp => (
        Icons.trending_up,
        colors.expense,
        l10n.digits(l10n.insightCategoryUp(categoryName, percent)),
      ),
      InsightKind.categoryDown => (
        Icons.trending_down,
        colors.income,
        l10n.digits(l10n.insightCategoryDown(categoryName, percent)),
      ),
      InsightKind.paceUp => (
        Icons.speed,
        colors.expense,
        l10n.digits(l10n.insightPaceUp(percent)),
      ),
      InsightKind.paceDown => (
        Icons.savings_outlined,
        colors.income,
        l10n.digits(l10n.insightPaceDown(percent)),
      ),
      InsightKind.topCategoryWeek => (
        Icons.leaderboard_outlined,
        colors.info,
        l10n.insightTopCategoryWeek(
          categoryName,
          formatMoneyIn(context, insight.amount!),
        ),
      ),
      InsightKind.noSpendDays => (
        Icons.celebration_outlined,
        colors.success,
        l10n.digits(l10n.insightNoSpendDays(insight.count ?? 0)),
      ),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}
