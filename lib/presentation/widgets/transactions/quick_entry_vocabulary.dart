import '../../../data/catalog/account_presets.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/usecases/transactions/quick_entry.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../accounts/account_visuals.dart';
import '../categories/category_localization.dart';

/// The names a one-line entry may use: visible categories and [accounts] in
/// the app's language and as stored, plus what past notes teach.
QuickEntryVocabulary quickEntryVocabularyOf(
  AppLocalizations l10n, {
  required List<Category> categories,
  required List<Account> accounts,
  required List<FinancialTransaction> transactions,
}) => QuickEntryVocabulary(
  categories: [
    for (final category in categories)
      if (!category.isHidden)
        (
          id: category.id,
          type: category.type,
          names: [category.name, localizedCategoryName(l10n, category)],
        ),
  ],
  accounts: [
    for (final account in accounts)
      (
        id: account.id,
        names: [
          account.name,
          localizedAccountName(l10n, account),
          if (accountPresetById(account.presetId) case final preset?) ...[
            preset.nameAr,
            preset.nameEn,
          ],
          ...?quickEntryAccountAliases[account.kind],
        ],
      ),
  ],
  learned: learnedCategories(transactions),
);
