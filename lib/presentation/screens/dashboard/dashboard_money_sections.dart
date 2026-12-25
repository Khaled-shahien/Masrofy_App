import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/usecases/accounts/account_balances.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routing/app_routes.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/plan/bills_cubit.dart';
import '../../cubits/plan/debts_cubit.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/layout/grouped_row.dart';
import '../../widgets/layout/hero_card.dart';
import '../../widgets/layout/icon_badge.dart';
import '../../widgets/layout/section_header.dart';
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
    final colors = context.appColors;
    final active = overview.active;
    return HeroCard(
      key: const ValueKey('dashboard-balance-card'),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.ml,
              end: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.dashboardTotalBalance,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onHeroMuted,
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: colors.onHero,
                  ),
                  onPressed: () => context.go(AppRoutes.accounts),
                  child: Text(l10n.dashboardSeeAll),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.ml),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Shrinks a long balance instead of breaking it in two.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: AnimatedMoneyText(
                    overview.available,
                    style: textTheme.displaySmall?.copyWith(
                      color: colors.onHero,
                    ),
                  ),
                ),
                if (overview.creditCardDebt.isPositive)
                  Text(
                    '${l10n.accountsCardDebtLabel}: '
                    '${formatMoneyIn(context, overview.creditCardDebt)}',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onHeroMuted,
                    ),
                  ),
              ],
            ),
          ),
          if (active.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            // Takes the height of its content, so 200 % text still fits.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                spacing: AppSpacing.xs,
                children: [
                  for (final balance in active.take(8))
                    _AccountPill(balance: balance),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountPill extends StatelessWidget {
  const _AccountPill({required this.balance});

  final AccountBalance balance;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: Material(
        color: colors.onHero.withValues(alpha: 0.11),
        borderRadius: AppRadii.control,
        child: InkWell(
          borderRadius: AppRadii.control,
          onTap: () => context.push(
            '${AppRoutes.accounts}/${balance.account.id}',
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Icon(
                  accountIcon(balance.account.iconKey),
                  color: colors.heroAccent,
                  size: AppIconSizes.ml,
                ),
                const SizedBox(width: AppSpacing.xs),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      localizedAccountName(
                        AppLocalizations.of(context),
                        balance.account,
                      ),
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onHeroMuted,
                      ),
                    ),
                    MoneyText(
                      balance.balance,
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.onHero,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          l10n.dashboardUpcomingTitle,
          actionLabel: l10n.dashboardSeeAll,
          onAction: () => context.go('${AppRoutes.plan}?tab=1'),
        ),
        GroupedCard(
          children: [
            for (final bill in upcoming.take(3))
              BillCard(bill: bill, compact: true),
          ],
        ),
      ],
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
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Card(
        child: InkWell(
          onTap: () => context.go('${AppRoutes.plan}?tab=3'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                IconBadge(icon: Icons.handshake_outlined, color: colors.info),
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
