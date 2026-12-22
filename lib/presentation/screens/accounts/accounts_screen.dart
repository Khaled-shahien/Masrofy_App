import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/usecases/accounts/account_balances.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/empty_state.dart';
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
    final groups = <AccountKind, List<AccountBalance>>{};
    for (final balance in active) {
      groups.putIfAbsent(balance.account.kind, () => []).add(balance);
    }

    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: responsivePagePadding(constraints),
        children: [
          _TotalsCard(overview: overview),
          // Directly under the totals it explains. At the end of a short
          // list the floating Add button covered it and nothing scrolled.
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.accountsManualNote,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              FilledButton.tonalIcon(
                key: const ValueKey('accounts-add-button'),
                onPressed: () => showAccountEditorSheet(context),
                icon: const Icon(Icons.add),
                label: Text(l10n.addAccount),
              ),
              if (active.length >= 2)
                OutlinedButton.icon(
                  key: const ValueKey('accounts-transfer-button'),
                  onPressed: () => showAddTransactionSheet(
                    context,
                    mode: TransactionEntryMode.transfer,
                  ),
                  icon: const Icon(Icons.swap_horiz),
                  label: Text(l10n.transferAction),
                ),
            ],
          ),
          for (final MapEntry(key: kind, value: balances)
              in groups.entries) ...[
            const SizedBox(height: AppSpacing.md),
            _SectionTitle(accountKindLabel(l10n, kind)),
            for (final balance in balances)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: AccountTile(balance: balance),
              ),
          ],
          if (archived.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _SectionTitle(l10n.accountsArchivedSection),
            for (final balance in archived)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: AccountTile(balance: balance),
              ),
          ],
        ],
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
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      color: colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.accountsAvailableLabel,
              style: textTheme.titleSmall?.copyWith(
                color: colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: AnimatedMoneyText(
                overview.available,
                style: textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            if (overview.creditCardDebt.isPositive) ...[
              const SizedBox(height: AppSpacing.sm),
              _TotalsRow(
                label: l10n.accountsCardDebtLabel,
                child: MoneyText(overview.creditCardDebt),
              ),
              _TotalsRow(
                label: l10n.accountsNetLabel,
                child: MoneyText(overview.netPosition),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TotalsRow extends StatelessWidget {
  const _TotalsRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxs),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          child,
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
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
    final subtitle = <String>[
      if (account.kind.isLiability && balance.balance.isNegative)
        l10n.accountOwedLabel(formatMoneyIn(context, -balance.balance)),
      if (available != null)
        l10n.accountAvailableCredit(formatMoneyIn(context, available)),
      if (!account.includeInTotal && !account.kind.isLiability)
        l10n.accountExcludedFromTotal,
    ];
    return Card(
      child: ListTile(
        key: ValueKey('account-tile-${account.id}'),
        leading: AccountAvatar(account: account),
        title: Text(
          localizedAccountName(AppLocalizations.of(context), account),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: subtitle.isEmpty ? null : Text(subtitle.join(' · ')),
        trailing: MoneyText(
          balance.balance,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        onTap: () => context.push('/accounts/${account.id}'),
      ),
    );
  }
}
