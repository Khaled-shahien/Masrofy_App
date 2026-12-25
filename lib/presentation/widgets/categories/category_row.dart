import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../accounts/account_visuals.dart';
import '../layout/icon_badge.dart';

/// One category with its day-to-day controls: account, edit, visibility.
class CategoryRow extends StatelessWidget {
  const CategoryRow({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.isHidden,
    required this.defaultAccountId,
    required this.onVisibilityChanged,
    required this.onDefaultAccountChanged,
    this.onEdit,
    this.isSaving = false,
    super.key,
  });

  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final bool isHidden;
  final String? defaultAccountId;
  final ValueChanged<bool> onVisibilityChanged;
  final ValueChanged<String?> onDefaultAccountChanged;
  final VoidCallback? onEdit;
  final bool isSaving;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accountId = defaultAccountId;
    final subtitle = l10n.details([
      if (isHidden) l10n.categoryHidden,
      if (accountId != null)
        l10n.categoryDefaultWalletValue(
          accountNameFor(
            l10n,
            context.watch<AccountsCubit>().state,
            accountId,
          ),
        ),
    ]);

    return Padding(
      key: ValueKey('category-card-$id'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: AnimatedOpacity(
              duration: AppDurations.fast,
              opacity: isHidden ? 0.72 : 1,
              child: Row(
                children: [
                  IconBadge(icon: icon, color: color),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium,
                        ),
                        if (subtitle.isNotEmpty)
                          Text(subtitle, style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (onEdit != null)
            IconButton(
              key: ValueKey('category-edit-$id'),
              tooltip: l10n.editCategoryLabel(name),
              onPressed: isSaving ? null : onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
          _WalletMenu(
            categoryId: id,
            accountId: accountId,
            enabled: !isSaving,
            onChanged: onDefaultAccountChanged,
          ),
          Semantics(
            label: isHidden
                ? l10n.showCategoryLabel(name)
                : l10n.hideCategoryLabel(name),
            child: Switch(
              key: ValueKey('category-visibility-$id'),
              value: !isHidden,
              onChanged: isSaving ? null : onVisibilityChanged,
            ),
          ),
        ],
      ),
    );
  }
}

/// Which account new entries in this category start with.
class _WalletMenu extends StatelessWidget {
  const _WalletMenu({
    required this.categoryId,
    required this.accountId,
    required this.enabled,
    required this.onChanged,
  });

  final String categoryId;
  final String? accountId;
  final bool enabled;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return PopupMenuButton<String>(
      key: ValueKey('category-wallet-$categoryId'),
      enabled: enabled,
      tooltip: l10n.changeDefaultWallet,
      icon: Icon(
        accountId == null
            ? Icons.account_balance_wallet_outlined
            : Icons.account_balance_wallet,
      ),
      iconColor: accountId == null ? scheme.onSurfaceVariant : scheme.primary,
      initialValue: accountId ?? '',
      onSelected: (value) => onChanged(value.isEmpty ? null : value),
      itemBuilder: (context) => [
        PopupMenuItem(value: '', child: Text(l10n.categoryNoDefaultWallet)),
        for (final account in watchActiveAccounts(context))
          PopupMenuItem(
            value: account.id,
            child: Text(localizedAccountName(l10n, account)),
          ),
      ],
    );
  }
}
