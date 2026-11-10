import '../../domain/entities/export_labels.dart';
import '../../domain/entities/transaction_type.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/categories/category_localization.dart';

/// Export labels in the active app language (AUDIT L-5).
ExportLabels exportLabelsFor(AppLocalizations l10n) {
  return ExportLabels(
    date: l10n.transactionDateLabel,
    type: l10n.transactionTypeLabel,
    category: l10n.transactionCategoryLabel,
    amount: l10n.transactionAmountLabel,
    wallet: l10n.transactionWalletLabel,
    person: l10n.transactionPersonLabel,
    note: l10n.transactionNoteLabel,
    metric: l10n.exportMetricHeader,
    value: l10n.exportValueHeader,
    income: l10n.summaryIncome,
    expenses: l10n.summaryExpense,
    net: l10n.exportNetLabel,
    transactionCount: l10n.exportTransactionCountLabel,
    dailyAverage: l10n.exportDailyAverageLabel,
    categories: l10n.exportCategoriesHeading,
    typeName: (type) => switch (type) {
      TransactionType.income => l10n.transactionTypeIncome,
      TransactionType.expense => l10n.transactionTypeExpense,
    },
    walletName: (wallet) => localizedWalletName(l10n, wallet),
    categoryName: (category, id) => category == null
        ? l10n.unknownCategory
        : localizedCategoryName(l10n, category),
  );
}
