import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/account_movement.dart';
import '../../../domain/entities/debt.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/usecases/accounts/account_balances.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/transactions/transactions_cubit.dart';
import '../../cubits/transactions/transactions_state.dart';
import '../../widgets/accounts/account_failure_text.dart';
import '../../widgets/accounts/account_visuals.dart';
import '../../widgets/categories/category_localization.dart';
import '../../widgets/categories/category_visual_registry.dart';
import '../../widgets/feedback/app_snack.dart';
import '../../widgets/layout/grouped_row.dart';
import '../../widgets/layout/hero_card.dart';
import '../../widgets/layout/icon_badge.dart';
import '../../widgets/layout/quick_action.dart';
import '../../widgets/layout/section_header.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/money_text.dart';
import '../../widgets/privacy/financial_privacy.dart';
import '../../widgets/transactions/add_transaction_sheet.dart';
import '../../widgets/transactions/show_add_transaction_sheet.dart';
import '../../widgets/transactions/transaction_formatters.dart';
import '../not_found_screen.dart';
import '../plan/circle_sheets.dart';
import 'account_editor_sheet.dart';
import 'reconcile_dialog.dart';

/// One account: balance, actions and every movement that affected it.
class AccountDetailsScreen extends StatelessWidget {
  const AccountDetailsScreen({required this.accountId, super.key});

  final String accountId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accounts = context.watch<AccountsCubit>().state;
    final balance = accounts.overview.byId(accountId);
    if (accounts.status == AccountsStatus.ready && balance == null) {
      return const NotFoundScreen();
    }
    if (balance == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const LoadingSkeleton(),
      );
    }
    final account = balance.account;
    final transactions = context.select<TransactionsCubit, TransactionsState>(
      (cubit) => cubit.state,
    );
    final items = _activityFor(
      l10n: l10n,
      accounts: accounts,
      transactions: transactions,
    );
    if (!account.openingBalance.isZero) {
      items.add(
        _ActivityItem(
          date: account.createdAt,
          title: l10n.accountOpeningEntry,
          icon: Icons.flag_outlined,
          amount: account.openingBalance,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          localizedAccountName(AppLocalizations.of(context), account),
        ),
        actions: [
          IconButton(
            tooltip: l10n.commonEdit,
            onPressed: () => showAccountEditorSheet(context, account: account),
            icon: const Icon(Icons.edit_outlined),
          ),
          PopupMenuButton<_MenuAction>(
            onSelected: (action) => _onMenu(context, action, balance),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _MenuAction.archive,
                child: Text(
                  account.isArchived
                      ? l10n.accountUnarchiveAction
                      : l10n.accountArchiveAction,
                ),
              ),
              PopupMenuItem(
                value: _MenuAction.delete,
                child: Text(l10n.accountDeleteAction),
              ),
            ],
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => _ActivityList(
          padding: responsivePagePadding(constraints),
          items: items,
          header: [
            HeroCard(child: _AccountBalanceHeader(balance: balance)),
            if (!account.isArchived) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final action in [
                    QuickAction(
                      icon: Icons.add,
                      label: l10n.addTransactionTitle,
                      onTap: () => showAddTransactionSheet(
                        context,
                        accountId: account.id,
                      ),
                    ),
                    if (accounts.activeAccounts.length >= 2)
                      QuickAction(
                        icon: Icons.swap_horiz,
                        label: l10n.transferModeLabel,
                        onTap: () => showAddTransactionSheet(
                          context,
                          mode: TransactionEntryMode.transfer,
                          accountId: account.id,
                        ),
                      ),
                    QuickAction(
                      key: const ValueKey('account-reconcile-button'),
                      icon: Icons.tune,
                      label: l10n.reconcileAction,
                      onTap: () => showReconcileDialog(context, balance),
                    ),
                  ])
                    Expanded(child: action),
                ],
              ),
            ],
            SectionHeader(l10n.accountActivityTitle),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text(
                  l10n.accountActivityEmpty,
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<_ActivityItem> _activityFor({
    required AppLocalizations l10n,
    required AccountsState accounts,
    required TransactionsState transactions,
  }) {
    final categories = {for (final c in transactions.categories) c.id: c};
    final items = <_ActivityItem>[
      for (final transaction in transactions.transactions)
        if (transaction.accountId == accountId)
          _ActivityItem(
            date: transaction.date,
            title: categories[transaction.categoryId] == null
                ? l10n.unknownCategory
                : localizedCategoryName(
                    l10n,
                    categories[transaction.categoryId]!,
                  ),
            subtitle: transaction.note,
            icon: categoryIconFor(
              categories[transaction.categoryId]?.iconKey ?? 'category',
            ),
            color: switch (categories[transaction.categoryId]) {
              final category? => Color(category.colorValue),
              null => null,
            },
            amount: transaction.balanceEffect,
            transaction: transaction,
          ),
      for (final movement in accounts.movements)
        if (movement.fromAccountId == accountId ||
            movement.toAccountId == accountId)
          _ActivityItem(
            date: movement.date,
            title: _movementTitle(l10n, accounts, movement),
            subtitle: movement.note,
            icon: movement.kind == MovementKind.transfer
                ? Icons.swap_horiz
                : Icons.tune,
            amount: movement.effectOn(accountId),
            movement: movement,
          ),
      for (final debt in accounts.debts)
        for (final entry in debt.entries)
          if (entry.accountId == accountId)
            _ActivityItem(
              date: entry.date,
              title: l10n.details([
                _debtEntryLabel(l10n, debt, entry),
                debt.personName,
              ]),
              subtitle: entry.note,
              icon: Icons.handshake_outlined,
              amount: debt.accountEffectOf(entry),
            ),
    ]..sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  String _movementTitle(
    AppLocalizations l10n,
    AccountsState accounts,
    AccountMovement movement,
  ) {
    if (movement.kind == MovementKind.adjustment) {
      return l10n.movementAdjustment;
    }
    return movement.fromAccountId == accountId
        ? l10n.movementTransferTo(
            accountNameFor(l10n, accounts, movement.toAccountId!),
          )
        : l10n.movementTransferFrom(
            accountNameFor(l10n, accounts, movement.fromAccountId!),
          );
  }

  Future<void> _onMenu(
    BuildContext context,
    _MenuAction action,
    AccountBalance balance,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final cubit = context.read<AccountsCubit>();
    final account = balance.account;
    switch (action) {
      case _MenuAction.archive:
        final ok = await cubit.setArchived(
          account.id,
          archived: !account.isArchived,
        );
        if (!ok) {
          _showFailure(messenger, l10n, cubit);
          return;
        }
        showAppSnackOn(
          messenger,
          l10n,
          account.isArchived
              ? l10n.accountUnarchivedMessage
              : l10n.accountArchivedMessage,
          cue: FeedbackCue.success,
        );
      case _MenuAction.delete:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              l10n.accountDeleteConfirmTitle(
                localizedAccountName(l10n, account),
              ),
            ),
            content: Text(l10n.accountDeleteConfirmBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.commonCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.commonDelete),
              ),
            ],
          ),
        );
        if (confirmed != true) {
          return;
        }
        final deleted = await cubit.deleteAccount(account.id);
        if (deleted) {
          navigator.pop();
          showAppSnackOn(
            messenger,
            l10n,
            l10n.accountDeletedMessage,
            cue: FeedbackCue.removal,
          );
        } else {
          _showFailure(messenger, l10n, cubit);
        }
    }
  }

  void _showFailure(
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
    AccountsCubit cubit,
  ) => showAppSnackOn(
    messenger,
    l10n,
    localizedAccountFailure(l10n, cubit.state.failure ?? AccountsFailure.save),
    cue: FeedbackCue.error,
  );
}

class _AccountBalanceHeader extends StatelessWidget {
  const _AccountBalanceHeader({required this.balance});

  final AccountBalance balance;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final account = balance.account;
    final muted = textTheme.bodyMedium?.copyWith(color: colors.onHeroMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(accountIcon(account.iconKey), color: colors.heroAccent),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(accountKindLabel(l10n, account.kind), style: muted),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: AnimatedMoneyText(
            balance.balance,
            style: textTheme.displaySmall?.copyWith(color: colors.onHero),
          ),
        ),
        if (balance.availableCredit case final credit?)
          Text(
            l10n.accountAvailableCredit(formatMoneyIn(context, credit)),
            style: muted,
          ),
      ],
    );
  }
}

String _debtEntryLabel(AppLocalizations l10n, Debt debt, DebtEntry entry) {
  if (debt.circle != null) {
    return circleEntryLabel(l10n, entry);
  }
  if (entry.kind == DebtEntryKind.repayment) {
    return l10n.debtEntryRepayment;
  }
  return debt.direction == DebtDirection.owedToMe
      ? l10n.debtEntryLent
      : l10n.debtEntryBorrowed;
}

enum _MenuAction { archive, delete }

class _ActivityItem {
  const _ActivityItem({
    required this.date,
    required this.title,
    required this.icon,
    required this.amount,
    this.color,
    this.subtitle,
    this.transaction,
    this.movement,
  });

  final DateTime date;
  final String title;
  final String? subtitle;
  final IconData icon;

  /// The category's colour; transfers and other entries use a neutral one.
  final Color? color;

  /// Signed effect on this account.
  final Money amount;
  final FinancialTransaction? transaction;
  final AccountMovement? movement;
}

/// Builds rows as they scroll into view: an account can hold years of
/// activity.
class _ActivityList extends StatelessWidget {
  const _ActivityList({
    required this.padding,
    required this.header,
    required this.items,
  });

  final EdgeInsets padding;
  final List<Widget> header;
  final List<_ActivityItem> items;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: padding.copyWith(bottom: 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: header,
            ),
          ),
        ),
        SliverPadding(
          padding: padding.copyWith(top: 0),
          sliver: SliverList.builder(
            itemCount: items.length,
            itemBuilder: (context, index) => GroupedRow(
              isFirst: index == 0,
              isLast: index == items.length - 1,
              child: _ActivityTile(item: items[index]),
            ),
          ),
        ),
      ],
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.item});

  final _ActivityItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final positive = !item.amount.isNegative;
    final details = l10n.details([
      formatShortDate(item.date, localeName: l10n.localeName),
      if (item.subtitle case final note? when note.isNotEmpty) note,
    ]);
    final transaction = item.transaction;
    final movement = item.movement;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      leading: IconBadge(
        icon: item.icon,
        color: item.color ?? context.appColors.info,
      ),
      title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(details, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text(
        formatSignedMoney(
          item.amount,
          localeName: l10n.localeName,
          currencySymbol: l10n.currencySymbol,
          obscure: financialAmountsObscured(context),
        ),
        textDirection: TextDirection.ltr,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: positive ? context.appColors.income : null,
        ),
      ),
      onTap: transaction != null
          ? () => showAddTransactionSheet(context, transaction: transaction)
          : movement != null && movement.kind == MovementKind.transfer
          ? () => showAddTransactionSheet(context, movement: movement)
          : movement != null
          ? () => _confirmDeleteAdjustment(context, movement)
          : null,
    );
  }

  Future<void> _confirmDeleteAdjustment(
    BuildContext context,
    AccountMovement movement,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<AccountsCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.movementAdjustment),
        content: Text(movement.note ?? l10n.reconcileExplanation),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    final removed = await cubit.deleteMovement(movement.id);
    showAppSnackOn(
      messenger,
      l10n,
      removed == null ? l10n.commonDeleteFailed : l10n.movementDeletedMessage,
      cue: removed == null ? FeedbackCue.error : FeedbackCue.removal,
      onUndo: removed == null ? null : () => cubit.restoreMovement(removed),
    );
  }
}
