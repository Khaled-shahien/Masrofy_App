import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../models/transaction_row.dart';
import '../accounts/account_visuals.dart';
import '../categories/category_localization.dart';
import '../categories/category_visual_registry.dart';
import '../layout/icon_badge.dart';
import '../layout/trailing_slot.dart';
import '../privacy/financial_privacy.dart';
import 'transaction_formatters.dart';

/// One recorded expense, income or refund, or a whole split purchase.
///
/// Expenses keep the text colour and income is green: in a list where most
/// rows are expenses, red everywhere said nothing. The sign carries the
/// direction for everyone.
class TransactionListTile extends StatelessWidget {
  const TransactionListTile({
    required this.transaction,
    required this.category,
    this.onTap,
    this.onDelete,
    this.showDate = true,
    super.key,
  }) : otherCategories = const [],
       total = null;

  /// One row for all parts of a split purchase: every category by name and
  /// what they cost together.
  TransactionListTile.row(
    TransactionRow row, {
    required Map<String, Category> categoriesById,
    this.onTap,
    this.onDelete,
    this.showDate = true,
    super.key,
  }) : transaction = row.first,
       category = categoriesById[row.first.categoryId],
       otherCategories = [
         for (final id in row.categoryIds.skip(1)) categoriesById[id],
       ],
       total = row.parts.length > 1 ? row.amount : null;

  final FinancialTransaction transaction;
  final Category? category;

  /// Categories of the other parts; `null` for one that no longer exists.
  final List<Category?> otherCategories;

  /// Shown instead of the transaction's own amount.
  final Money? total;
  final VoidCallback? onTap;

  /// Adds swipe to delete, after a confirmation.
  final VoidCallback? onDelete;

  /// Off in lists that already group by day.
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final l10n = AppLocalizations.of(context);
    final accountId = transaction.accountId;
    final accountName = context.select<AccountsCubit, String?>(
      (cubit) => accountId == null
          ? null
          : accountNameFor(l10n, cubit.state, accountId),
    );
    final category = this.category;
    final categoryName = l10n.details([
      for (final category in [category, ...otherCategories])
        category == null
            ? l10n.unknownCategory
            : localizedCategoryName(l10n, category),
    ]);
    final amountText = formatTransactionAmount(
      transaction.copyWith(amount: total),
      localeName: l10n.localeName,
      currencySymbol: l10n.currencySymbol,
      obscure: financialAmountsObscured(context),
    );
    final typeLabel = transaction.isRefund
        ? l10n.transactionTypeRefund
        : transaction.type == TransactionType.expense
        ? l10n.transactionTypeExpenseForm
        : l10n.transactionTypeIncomeForm;
    final subtitle = _subtitle(l10n, accountName);
    final mutedIcon = colorScheme.onSurfaceVariant;

    // A custom row instead of ListTile: ListTile rejects trailing content
    // wider than its slot, which long amounts hit at large text sizes.
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          IconBadge(
            icon: category == null
                ? Icons.category_outlined
                : categoryIconFor(category.iconKey),
            color: category == null
                ? colorScheme.outline
                : Color(category.colorValue),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  categoryName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          if (transaction.isSplit) ...[
            Icon(
              Icons.call_split,
              size: 16,
              semanticLabel: l10n.splitBadge,
              color: mutedIcon,
            ),
            const SizedBox(width: AppSpacing.xxs),
          ],
          if (transaction.receiptId != null) ...[
            Icon(
              Icons.attach_file,
              size: 16,
              semanticLabel: l10n.receiptAttached,
              color: mutedIcon,
            ),
            const SizedBox(width: AppSpacing.xxs),
          ],
          TrailingSlot(
            child: Text(
              amountText,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.end,
              semanticsLabel: '$typeLabel $amountText',
              style: textTheme.titleMedium?.copyWith(
                color: transaction.balanceEffect.isNegative
                    ? colorScheme.onSurface
                    : colors.income,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );

    final onDelete = this.onDelete;
    // One node per row: category, date, account, note, then the amount.
    final tile = MergeSemantics(
      child: Semantics(
        button: onTap != null,
        // Swiping has no equivalent for screen readers; this puts the same
        // action in their actions menu.
        customSemanticsActions: onDelete == null
            ? null
            : {
                CustomSemanticsAction(
                  label: l10n.transactionDeleteTooltip,
                ): () =>
                    _confirmDelete(context),
              },
        child: InkWell(onTap: onTap, child: row),
      ),
    );
    if (onDelete == null) {
      return tile;
    }
    return Dismissible(
      key: ValueKey('swipe-${transaction.id}'),
      direction: DismissDirection.endToStart,
      // Always springs back: the row leaves when the data says so, which
      // also covers a delete that fails.
      confirmDismiss: (_) async {
        await _confirmDelete(context);
        return false;
      },
      background: ColoredBox(
        color: colorScheme.errorContainer,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Icon(
              Icons.delete_outline,
              color: colorScheme.onErrorContainer,
            ),
          ),
        ),
      ),
      child: tile,
    );
  }

  String _subtitle(AppLocalizations l10n, String? accountName) => l10n.details([
    if (transaction.isRefund) l10n.transactionTypeRefund,
    if (showDate)
      formatShortDate(transaction.date, localeName: l10n.localeName),
    ?accountName,
    if (transaction.note case final note? when note.isNotEmpty) note,
    if (transaction.personName case final person? when person.isNotEmpty)
      person,
  ]);

  Future<void> _confirmDelete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.transactionDeleteTooltip),
        content: Text(l10n.transactionDeleteConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      onDelete?.call();
    }
  }
}
