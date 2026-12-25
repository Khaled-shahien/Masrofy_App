import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/transactions/transactions_cubit.dart';
import '../accounts/account_visuals.dart';
import '../categories/category_localization.dart';
import '../categories/category_visual_registry.dart';
import '../feedback/app_snack.dart';
import '../layout/icon_badge.dart';
import '../layout/quick_action.dart';
import '../money_text.dart';
import '../privacy/financial_privacy.dart';
import 'add_transaction_sheet.dart';
import 'receipt_widgets.dart';
import 'transaction_formatters.dart';

/// Everything recorded about one transaction, with duplicate, refund, edit
/// and delete.
class _TransactionDetailsSheet extends StatelessWidget {
  const _TransactionDetailsSheet({
    required this.parentContext,
    required this.transaction,
    required this.category,
  });

  final BuildContext parentContext;
  final FinancialTransaction transaction;
  final Category? category;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categoryName = category == null
        ? l10n.unknownCategory
        : localizedCategoryName(l10n, category!);
    final obscureAmount = financialAmountsObscured(context);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final typeName = transaction.isRefund
        ? l10n.transactionTypeRefund
        : localizedTransactionType(l10n, transaction.type);

    return Semantics(
      key: const ValueKey('transaction-details-sheet'),
      container: true,
      explicitChildNodes: true,
      label: l10n.transactionDetailsTitle,
      child: SafeArea(
        // Scrolls: a split with a photo and note is taller than small screens.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                child: IconBadge(
                  icon: category == null
                      ? Icons.category_outlined
                      : categoryIconFor(category!.iconKey),
                  color: category == null
                      ? scheme.outline
                      : Color(category!.colorValue),
                  size: 64,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                formatTransactionAmount(
                  transaction,
                  localeName: l10n.localeName,
                  currencySymbol: l10n.currencySymbol,
                  obscure: obscureAmount,
                ),
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: textTheme.displaySmall?.copyWith(
                  color: transaction.balanceEffect.isNegative
                      ? null
                      : context.appColors.income,
                ),
              ),
              Text(
                categoryName,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium,
              ),
              Text(
                typeName,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              Card(
                color: scheme.surfaceContainer,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: [
                      _DetailRow(
                        label: l10n.transactionDateLabel,
                        value: formatDay(
                          transaction.date,
                          localeName: l10n.localeName,
                        ),
                      ),
                      if (transaction.accountId case final accountId?)
                        _DetailRow(
                          label: l10n.transactionWalletLabel,
                          value: accountNameFor(
                            l10n,
                            context.watch<AccountsCubit>().state,
                            accountId,
                          ),
                        ),
                      if (transaction.personName?.trim().isNotEmpty ?? false)
                        _DetailRow(
                          label: l10n.transactionPersonLabel,
                          value: transaction.personName!,
                        ),
                      if (transaction.note?.trim().isNotEmpty ?? false)
                        _DetailRow(
                          label: l10n.transactionNoteLabel,
                          value: transaction.note!,
                        ),
                      if (transaction.splitGroupId case final group?)
                        _SplitDetails(group: group),
                      if (transaction.receiptId case final receiptId?)
                        if (receiptServiceOf(context) case final receipts?)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.sm),
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: ReceiptThumbnail(
                                service: receipts,
                                receiptId: receiptId,
                                size: 96,
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final action in [
                    QuickAction(
                      icon: Icons.edit_outlined,
                      label: l10n.editTransactionTitle,
                      onTap: () => _reopen(context, transaction),
                    ),
                    QuickAction(
                      key: const ValueKey('transaction-duplicate-button'),
                      icon: Icons.copy_outlined,
                      label: l10n.transactionDuplicate,
                      onTap: () =>
                          _reopen(context, transaction, asTemplate: true),
                    ),
                    if (transaction.type == TransactionType.expense &&
                        !transaction.isRefund)
                      QuickAction(
                        key: const ValueKey('transaction-refund-button'),
                        icon: Icons.undo,
                        label: l10n.transactionRecordRefund,
                        onTap: () => _reopen(
                          context,
                          transaction.copyWith(isRefund: true),
                          asTemplate: true,
                        ),
                      ),
                    QuickAction(
                      icon: Icons.delete_outline,
                      label: l10n.transactionDeleteTooltip,
                      destructive: true,
                      onTap: () => _confirmDelete(context, l10n),
                    ),
                  ])
                    Expanded(child: action),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _reopen(
    BuildContext context,
    FinancialTransaction transaction, {
    bool asTemplate = false,
  }) {
    Navigator.of(context).pop();
    unawaited(
      _showEditTransaction(parentContext, transaction, asTemplate: asTemplate),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AppLocalizations localizations,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(localizations.transactionDeleteTooltip),
        content: Text(localizations.transactionDeleteConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(localizations.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(localizations.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    Navigator.of(context).pop();
    unawaited(deleteTransactionWithUndo(parentContext, transaction));
  }
}

/// The parts of a split purchase and its total.
class _SplitDetails extends StatelessWidget {
  const _SplitDetails({required this.group});

  final String group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<TransactionsCubit>().state;
    final categories = {for (final c in state.categories) c.id: c};
    final parts = [
      for (final item in state.transactions)
        if (item.splitGroupId == group) item,
    ]..sort((a, b) => a.id.compareTo(b.id));
    return Padding(
      key: const ValueKey('split-details'),
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.digits(l10n.splitDetailsTitle(parts.length)),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          for (final part in parts)
            _DetailRow(
              label: categories[part.categoryId] == null
                  ? l10n.unknownCategory
                  : localizedCategoryName(l10n, categories[part.categoryId]!),
              value: formatMoneyIn(context, part.amount),
            ),
          _DetailRow(
            label: l10n.splitTotal,
            value: formatMoneyIn(
              context,
              Money.sum(parts.map((p) => p.amount)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Deletes [transaction] and offers Undo in a snackbar.
Future<void> deleteTransactionWithUndo(
  BuildContext context,
  FinancialTransaction transaction,
) async {
  final l10n = AppLocalizations.of(context);
  final cubit = context.read<TransactionsCubit>();
  final messenger = ScaffoldMessenger.of(context);
  final deleted = await cubit.deleteWithParts(transaction.id);
  if (deleted.isEmpty) {
    return; // The failure snackbar is shown by MainShell.
  }
  showAppSnackOn(
    messenger,
    l10n,
    l10n.transactionDeletedMessage,
    onUndo: () => cubit.undoDeleteAll(deleted),
    cue: FeedbackCue.removal,
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens the details of [transaction].
Future<void> showTransactionDetails(
  BuildContext context,
  FinancialTransaction transaction,
  Category? category,
) {
  final cubit = context.read<TransactionsCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => BlocProvider.value(
      value: cubit,
      child: _TransactionDetailsSheet(
        parentContext: context,
        transaction: transaction,
        category: category,
      ),
    ),
  );
}

/// Edits [transaction], or with [asTemplate] starts a new one from it.
Future<void> _showEditTransaction(
  BuildContext context,
  FinancialTransaction transaction, {
  bool asTemplate = false,
}) {
  final cubit = context.read<TransactionsCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => BlocProvider.value(
      value: cubit,
      child: asTemplate
          ? AddTransactionSheet(template: transaction)
          : AddTransactionSheet(initialTransaction: transaction),
    ),
  );
}
