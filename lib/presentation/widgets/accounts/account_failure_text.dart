import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';

/// User-facing text for an [AccountsFailure].
String localizedAccountFailure(AppLocalizations l10n, AccountsFailure failure) {
  return switch (failure) {
    AccountsFailure.load => l10n.accountsLoadError,
    AccountsFailure.save => l10n.accountFailureSave,
    AccountsFailure.invalidName => l10n.accountNameRequired,
    AccountsFailure.invalidAmount => l10n.transactionAmountRequired,
    AccountsFailure.sameAccount => l10n.accountFailureSameAccount,
    AccountsFailure.unknownAccount => l10n.unknownAccount,
    AccountsFailure.archivedAccount => l10n.accountFailureArchived,
    AccountsFailure.accountInUse => l10n.accountFailureInUse,
  };
}
