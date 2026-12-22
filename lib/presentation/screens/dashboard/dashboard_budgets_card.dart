import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../di/service_locator.dart';
import '../../../domain/entities/budget_progress.dart';
import '../../../domain/entities/category.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routing/app_routes.dart';
import '../../cubits/budgets/budgets_cubit.dart';
import '../../cubits/budgets/budgets_state.dart';
import '../../widgets/categories/category_localization.dart';
import '../../widgets/money_text.dart';

/// The budgets closest to their limit; hidden without budgets.
class DashboardBudgetsCard extends StatelessWidget {
  const DashboardBudgetsCard({super.key});

  static const _shown = 3;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => serviceLocator<BudgetsCubit>()..load(),
      child: BlocBuilder<BudgetsCubit, BudgetsState>(
        builder: (context, state) {
          if (!state.hasProgress) {
            return const SizedBox.shrink();
          }
          final l10n = AppLocalizations.of(context);
          final closest = [...state.progress]
            ..sort((a, b) => b.progressRatio.compareTo(a.progressRatio));
          final categories = {for (final c in state.categories) c.id: c};
          return Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Card(
              key: const ValueKey('dashboard-budgets-card'),
              child: InkWell(
                borderRadius: AppRadii.card,
                onTap: () => context.go('${AppRoutes.plan}?tab=0'),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.sm,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.planBudgets,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      for (final progress in closest.take(_shown))
                        _BudgetLine(
                          progress: progress,
                          category: categories[progress.budget.categoryId],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BudgetLine extends StatelessWidget {
  const _BudgetLine({required this.progress, required this.category});

  final BudgetProgress progress;
  final Category? category;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<MasrofyThemeExtension>()!;
    final textTheme = Theme.of(context).textTheme;
    final color = switch (progress.status) {
      BudgetStatus.safe => colors.budgetSafe,
      BudgetStatus.approaching => colors.budgetWarning,
      BudgetStatus.exceeded => colors.budgetExceeded,
    };
    final over = progress.remainingAmount.isNegative;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xxs,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.xs,
            children: [
              Text(
                category == null
                    ? l10n.budgetCategoryUnavailable
                    : localizedCategoryName(l10n, category!),
                style: textTheme.bodyMedium,
              ),
              // Words, not only colour, say whether the limit has passed.
              Text(
                over
                    ? l10n.budgetOverBy(
                        formatMoneyIn(context, progress.remainingAmount.abs()),
                      )
                    : l10n.budgetLeft(
                        formatMoneyIn(context, progress.remainingAmount),
                      ),
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: over ? color : null,
                ),
              ),
            ],
          ),
          Semantics(
            label: l10n.digits('${progress.progressPercentage}%'),
            // The bar announces its own bare number as well.
            child: ExcludeSemantics(
              child: LinearProgressIndicator(
                minHeight: 6,
                value: progress.progressRatio.clamp(0.0, 1.0),
                color: color,
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHighest,
                borderRadius: AppRadii.pill,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
