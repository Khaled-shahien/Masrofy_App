import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/account.dart';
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

/// The account's name, or a neutral label when it no longer exists.
String accountNameFor(
  AppLocalizations l10n,
  AccountsState state,
  String accountId,
) => state.accountById(accountId)?.name ?? l10n.unknownAccount;

/// Active accounts from the app-wide [AccountsCubit], rebuilt on change.
List<Account> watchActiveAccounts(BuildContext context) =>
    context.select<AccountsCubit, List<Account>>(
      (cubit) => cubit.state.activeAccounts,
    );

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
