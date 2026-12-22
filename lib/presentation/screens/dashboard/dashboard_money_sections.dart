import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routing/app_routes.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/plan/bills_cubit.dart';
import '../../cubits/plan/debts_cubit.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/money_text.dart';
import '../plan/bills_tab.dart';

/// Total available money and a strip of the user's accounts.
class DashboardBalanceCard extends StatelessWidget {
  const DashboardBalanceCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final overview = context
        .select<AccountsCubit, AccountsState>(
          (cubit) => cubit.state,
        )
        .overview;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final active = overview.active;
    return Card(
      key: const ValueKey('dashboard-balance-card'),
      color: colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.dashboardTotalBalance,
                    style: textTheme.titleSmall?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: colorScheme.onPrimaryContainer,
                  ),
                  onPressed: () => context.go(AppRoutes.accounts),
                  child: Text(l10n.dashboardSeeAll),
                ),
              ],
            ),
            // Shrinks a long balance to fit instead of breaking it in two.
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: AnimatedMoneyText(
                overview.available,
                style: textTheme.headlineLarge?.copyWith(
                  color: colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (overview.creditCardDebt.isPositive)
              Text(
                '${l10n.accountsCardDebtLabel}: '
                '${formatMoneyIn(context, overview.creditCardDebt)}',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            if (active.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              // Wraps instead of a fixed-height strip so 200 % text fits.
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final balance in active.take(6))
                    ActionChip(
                      avatar: Icon(
                        accountIcon(balance.account.iconKey),
                        color: Color(balance.account.colorValue),
                        size: AppIconSizes.sm,
                      ),
                      label: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text:
                                  '${localizedAccountName(AppLocalizations.of(context), balance.account)}  ',
                            ),
                            TextSpan(
                              text: formatMoneyIn(context, balance.balance),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      onPressed: () => context.push(
                        '${AppRoutes.accounts}/${balance.account.id}',
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Bills overdue or due within a week; hidden when there are none.
class DashboardUpcomingSection extends StatelessWidget {
  const DashboardUpcomingSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final upcoming = context
        .select<BillsCubit, BillsState>(
          (cubit) => cubit.state,
        )
        .upcoming;
    if (upcoming.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.dashboardUpcomingTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => context.go('${AppRoutes.plan}?tab=1'),
                child: Text(l10n.dashboardSeeAll),
              ),
            ],
          ),
          for (final (index, bill) in upcoming.take(3).indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.xs),
            BillCard(bill: bill, compact: true),
          ],
        ],
      ),
    );
  }
}

/// Owed-to-me / I-owe totals; hidden without open debts.
class DashboardDebtsCard extends StatelessWidget {
  const DashboardDebtsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.select<DebtsCubit, DebtsState>((c) => c.state);
    if (state.open.isEmpty) {
      return const SizedBox.shrink();
    }
    final colors = Theme.of(context).extension<MasrofyThemeExtension>()!;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Card(
        child: InkWell(
          borderRadius: AppRadii.card,
          onTap: () => context.go('${AppRoutes.plan}?tab=3'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                const Icon(Icons.handshake_outlined),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.dashboardDebtsTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '${l10n.debtsOwedToMeTotal}: '),
                            TextSpan(
                              text: formatMoneyIn(context, state.owedToMe),
                              style: TextStyle(
                                color: colors.income,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '${l10n.debtsIOweTotal}: '),
                            TextSpan(
                              text: formatMoneyIn(context, state.iOwe),
                              style: TextStyle(
                                color: colors.expense,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
