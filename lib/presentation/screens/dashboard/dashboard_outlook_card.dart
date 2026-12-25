import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/usecases/debts/circle_schedule.dart';
import '../../../domain/usecases/outlook/spending_outlook.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routing/app_routes.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/plan/bills_cubit.dart';
import '../../widgets/layout/icon_badge.dart';
import '../../widgets/layout/progress_bar.dart';
import '../../widgets/money_text.dart';
import '../../widgets/transactions/transaction_formatters.dart';

/// The outlook for the state currently shown, or `null` when there is
/// nothing to say yet (no everyday money and no bills).
SpendingOutlook? watchSpendingOutlook(
  BuildContext context, {
  required List<FinancialTransaction> transactions,
  required DateTime today,
}) {
  final outlook = buildSpendingOutlook(
    overview: context.select((AccountsCubit cubit) => cubit.state.overview),
    rules: [
      for (final bill in context.select(
        (BillsCubit cubit) => cubit.state.bills,
      ))
        bill.rule,
      ...circleRules(
        context.select((AccountsCubit cubit) => cubit.state.debts),
      ),
    ],
    transactions: transactions,
    now: today,
  );
  return outlook == null ||
          (!outlook.spendable.isPositive && outlook.committed.isZero)
      ? null
      : outlook;
}

/// What is left to spend today, so that the money lasts.
class DashboardOutlookCard extends StatelessWidget {
  const DashboardOutlookCard({
    required this.transactions,
    required this.today,
    super.key,
  });

  final List<FinancialTransaction> transactions;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final outlook = watchSpendingOutlook(
      context,
      transactions: transactions,
      today: today,
    );
    if (outlook == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Card(
        key: const ValueKey('dashboard-outlook-card'),
        child: InkWell(
          onTap: () => context.push(AppRoutes.outlook),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: outlook.isShort
                ? _Shortage(outlook: outlook)
                : _TodayShare(outlook: outlook),
          ),
        ),
      ),
    );
  }
}

class _TodayShare extends StatelessWidget {
  const _TodayShare({required this.outlook});

  final SpendingOutlook outlook;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final over = outlook.leftToday.isNegative;
    final color = over
        ? colors.budgetExceeded
        : outlook.usedToday > 0.8
        ? colors.budgetWarning
        : colors.budgetSafe;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.outlookTodayTitle,
                style: textTheme.titleSmall,
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xs,
          children: [
            if (over)
              Text(
                l10n.outlookOverToday(
                  formatMoneyIn(context, outlook.leftToday.abs()),
                ),
                style: textTheme.titleMedium?.copyWith(color: color),
              )
            else ...[
              AnimatedMoneyText(
                outlook.leftToday,
                style: textTheme.headlineMedium,
              ),
              Text(
                l10n.outlookOfToday(formatMoneyIn(context, outlook.dayLimit)),
                style: textTheme.bodySmall,
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        // Fills with what was spent, like the budget bars.
        ProgressBar(value: outlook.usedToday, color: color),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.outlookUntil(
            formatShortDate(outlook.lastDay, localeName: l10n.localeName),
          ),
          style: textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _Shortage extends StatelessWidget {
  const _Shortage({required this.outlook});

  final SpendingOutlook outlook;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        IconBadge(
          icon: Icons.warning_amber_rounded,
          color: context.appColors.danger,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.outlookShortTitle, style: textTheme.titleSmall),
              Text(
                l10n.outlookShortBody(
                  formatMoneyIn(context, outlook.free.abs()),
                  formatShortDate(outlook.lastDay, localeName: l10n.localeName),
                ),
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right),
      ],
    );
  }
}
