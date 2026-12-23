import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/catalog/account_presets.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/usecases/accounts/account_balances.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';

/// Icons offered for accounts, by stable storage key.
const accountIconOptions = <String, IconData>{
  'payments': Icons.payments_outlined,
  'phone_android': Icons.phone_android_outlined,
  'bolt': Icons.bolt_outlined,
  'account_balance': Icons.account_balance_outlined,
  'credit_card': Icons.credit_card_outlined,
  'savings': Icons.savings_outlined,
  'wallet': Icons.account_balance_wallet_outlined,
  'work': Icons.work_outline,
  'home': Icons.home_outlined,
  'star': Icons.star_outline,
};

/// Contrast-checked swatches for account avatars.
const accountColorValues = <int>[
  0xFF2A9D8F,
  0xFFC62828,
  0xFF5E35B1,
  0xFF2E7D32,
  0xFFE65100,
  0xFF6A1B9A,
  0xFF1565C0,
  0xFF00838F,
  0xFF37474F,
  0xFF6D4C41,
];

IconData accountIcon(String iconKey) =>
    accountIconOptions[iconKey] ?? Icons.account_balance_wallet_outlined;

String accountKindLabel(AppLocalizations l10n, AccountKind kind) {
  return switch (kind) {
    AccountKind.cash => l10n.accountKindCash,
    AccountKind.mobileWallet => l10n.accountKindMobileWallet,
    AccountKind.bank => l10n.accountKindBank,
    AccountKind.debitCard => l10n.accountKindDebitCard,
    AccountKind.creditCard => l10n.accountKindCreditCard,
    AccountKind.savings => l10n.accountKindSavings,
    AccountKind.other => l10n.accountKindOther,
  };
}

/// The name to show for [account] in the active app language.
///
/// Accounts store the preset name in the language that was active when they
/// were created, so a default "كاش" account stayed Arabic after switching to
/// English. A name that still equals one of its preset's names follows the
/// app language; a name the user typed is shown exactly as written.
String localizedAccountName(AppLocalizations l10n, Account account) {
  final preset = accountPresetById(account.presetId);
  if (preset != null &&
      (account.name == preset.nameAr || account.name == preset.nameEn)) {
    return preset.nameFor(l10n.localeName.split('_').first);
  }
  return account.name;
}

/// The account's name, or a neutral label when it no longer exists.
String accountNameFor(
  AppLocalizations l10n,
  AccountsState state,
  String accountId,
) => switch (state.accountById(accountId)) {
  final account? => localizedAccountName(l10n, account),
  null => l10n.unknownAccount,
};

/// Active accounts from the app-wide [AccountsCubit], rebuilt on change.
List<Account> watchActiveAccounts(BuildContext context) =>
    context.select<AccountsCubit, List<Account>>(
      (cubit) => cubit.state.activeAccounts,
    );

/// Every account, archived ones last: past activity can still be filtered by
/// an account that is no longer in use.
List<Account> watchAllAccounts(BuildContext context) {
  final balances = context.select<AccountsCubit, List<AccountBalance>>(
    (cubit) => cubit.state.overview.balances,
  );
  return [
    for (final balance in balances)
      if (!balance.account.isArchived) balance.account,
    for (final balance in balances)
      if (balance.account.isArchived) balance.account,
  ];
}

/// Round tinted avatar for an account.
class AccountAvatar extends StatelessWidget {
  const AccountAvatar({required this.account, this.size = 40, super.key});

  final Account account;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = Color(account.colorValue);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          shape: BoxShape.circle,
        ),
        child: Icon(accountIcon(account.iconKey), color: color, size: size / 2),
      ),
    );
  }
}
