import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/usecases/accounts/account_balances.dart';
import '../../../domain/usecases/accounts/balance_history.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/transactions/transactions_cubit.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/charts/balance_history_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/layout/grouped_row.dart';
import '../../widgets/layout/hero_card.dart';
import '../../widgets/layout/section_header.dart';
import '../../widgets/load_error_view.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/money_text.dart';
import '../../widgets/transactions/add_transaction_sheet.dart';
import '../../widgets/transactions/show_add_transaction_sheet.dart';
import 'account_editor_sheet.dart';

/// Accounts tab: where the money is, grouped by account type.
class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<AccountsCubit, AccountsState>(
      builder: (context, state) {
        return switch (state.status) {
          AccountsStatus.loading => const LoadingSkeleton(),
          AccountsStatus.failure => LoadErrorView(
            title: l10n.accountsLoadError,
            onRetry: () => context.read<AccountsCubit>().retry(),
          ),
          AccountsStatus.ready => _AccountsContent(overview: state.overview),
        };
      },
    );
  }
}

class _AccountsContent extends StatelessWidget {
  const _AccountsContent({required this.overview});

  final AccountsOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (overview.balances.isEmpty) {
      return EmptyState(
        icon: Icons.account_balance_wallet_outlined,
        title: l10n.accountsEmptyTitle,
        body: l10n.accountsEmptyBody,
        action: FilledButton.icon(
          onPressed: () => showAccountEditorSheet(context),
          icon: const Icon(Icons.add),
          label: Text(l10n.addAccount),
        ),
      );
    }
    final active = overview.active;
    final archived = overview.balances
        .where((balance) => balance.account.isArchived)
        .toList(growable: false);
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: responsivePagePadding(constraints),
        children: [
          _TotalsCard(overview: overview),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  key: const ValueKey('accounts-add-button'),
                  onPressed: () => showAccountEditorSheet(context),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addAccount, textAlign: TextAlign.center),
                ),
              ),
              if (active.length >= 2) ...[
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('accounts-transfer-button'),
                    onPressed: () => showAddTransactionSheet(
                      context,
                      mode: TransactionEntryMode.transfer,
                    ),
                    icon: const Icon(Icons.swap_horiz),
                    label: Text(
                      l10n.transferModeLabel,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (active.isNotEmpty)
            GroupedCard(
              children: [
                for (final balance in active) AccountTile(balance: balance),
              ],
            ),
          const _BalanceHistory(),
          // Not at the very end: the floating Add button would cover it and
          // a short list does not scroll.
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(
              l10n.accountsManualNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          if (archived.isNotEmpty) ...[
            SectionHeader(
              l10n.accountsArchivedSection,
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            ),
            GroupedCard(
              children: [
                for (final balance in archived) AccountTile(balance: balance),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Hidden until there are two months to compare.
class _BalanceHistory extends StatelessWidget {
  const _BalanceHistory();

  @override
  Widget build(BuildContext context) {
    final transactions = context.select(
      (TransactionsCubit cubit) => cubit.state.transactions,
    );
    final state = context.watch<AccountsCubit>().state;
    final points = buildBalanceHistory(
      accounts: state.overview.balances.map((balance) => balance.account),
      transactions: transactions,
      movements: state.movements,
      debts: state.debts,
      now: DateTime.now(),
    );
    if (points.length < 2) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: BalanceHistoryCard(
        key: const ValueKey('balance-history-card'),
        points: points,
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.overview});

  final AccountsOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    return HeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.accountsAvailableLabel,
            style: textTheme.bodyMedium?.copyWith(color: colors.onHeroMuted),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: AnimatedMoneyText(
              overview.available,
              style: textTheme.displaySmall?.copyWith(color: colors.onHero),
            ),
          ),
          _MoneySplitBar(overview: overview),
          if (overview.creditCardDebt.isPositive) ...[
            const SizedBox(height: AppSpacing.sm),
            _TotalsRow(
              label: l10n.accountsCardDebtLabel,
              value: overview.creditCardDebt,
            ),
            _TotalsRow(
              label: l10n.accountsNetLabel,
              value: overview.netPosition,
            ),
          ],
        ],
      ),
    );
  }
}

/// How the available money is divided between accounts. Decoration: the same
/// figures are in the list below.
class _MoneySplitBar extends StatelessWidget {
  const _MoneySplitBar({required this.overview});

  final AccountsOverview overview;

  @override
  Widget build(BuildContext context) {
    final parts = [
      for (final balance in overview.active)
        if (!balance.account.kind.isLiability &&
            balance.account.includeInTotal &&
            balance.balance.isPositive)
          balance,
    ];
    if (parts.length < 2) {
      return const SizedBox.shrink();
    }
    final total = parts.fold(0, (sum, b) => sum + b.balance.minorUnits);
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: ClipRRect(
        borderRadius: AppRadii.pill,
        child: SizedBox(
          height: 8,
          child: Row(
            spacing: 2,
            children: [
              for (final (index, part) in parts.indexed)
                Expanded(
                  // A tiny account still gets a visible sliver.
                  flex: (part.balance.minorUnits * 1000 ~/ total).clamp(
                    12,
                    1000,
                  ),
                  child: ColoredBox(
                    color: Color.lerp(
                      colors.heroAccent,
                      colors.onHero.withValues(alpha: 0.35),
                      index / (parts.length - 1),
                    )!,
                    child: const SizedBox.expand(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TotalsRow extends StatelessWidget {
  const _TotalsRow({required this.label, required this.value});

  final String label;
  final Money value;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: context.appColors.onHero);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          MoneyText(value, style: style?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// One account row with its balance; opens the account page.
class AccountTile extends StatelessWidget {
  const AccountTile({required this.balance, super.key});

  final AccountBalance balance;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final account = balance.account;
    final available = balance.availableCredit;
    final kind = accountKindLabel(l10n, account.kind);
    final name = localizedAccountName(l10n, account);
    final subtitle = <String>[
      // "Cash · Cash" says nothing.
      if (kind != name) kind,
      if (account.kind.isLiability && balance.balance.isNegative)
        l10n.accountOwedLabel(formatMoneyIn(context, -balance.balance)),
      if (available != null)
        l10n.accountAvailableCredit(formatMoneyIn(context, available)),
      if (!account.includeInTotal && !account.kind.isLiability)
        l10n.accountExcludedFromTotal,
    ];
    return ListTile(
      key: ValueKey('account-tile-${account.id}'),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      leading: AccountAvatar(account: account),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle.isEmpty ? null : Text(l10n.details(subtitle)),
      trailing: MoneyText(
        balance.balance,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      onTap: () => context.push('/accounts/${account.id}'),
    );
  }
}
