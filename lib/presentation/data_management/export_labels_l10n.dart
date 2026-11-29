import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/export_labels.dart';
import '../../domain/entities/transaction_type.dart';
import '../../l10n/generated/app_localizations.dart';
import '../cubits/accounts/accounts_cubit.dart';
import '../widgets/accounts/account_visuals.dart';
import '../widgets/categories/category_localization.dart';

/// [exportLabelsFor] with account names from the app-wide [AccountsCubit].
ExportLabels exportLabelsOf(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  final accounts = context.read<AccountsCubit>().state;
  return exportLabelsFor(
    l10n,
    accountName: (id) => accountNameFor(l10n, accounts, id),
  );
}

/// Export labels in the active app language (AUDIT L-5).
ExportLabels exportLabelsFor(
  AppLocalizations l10n, {
  String Function(String accountId)? accountName,
}) {
  return ExportLabels(
    date: l10n.transactionDateLabel,
    type: l10n.transactionTypeLabel,
    category: l10n.transactionCategoryLabel,
    amount: l10n.transactionAmountLabel,
    account: l10n.transactionWalletLabel,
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
    refund: l10n.transactionTypeRefund,
    accountName: accountName ?? (_) => l10n.unknownAccount,
    categoryName: (category, id) => category == null
        ? l10n.unknownCategory
        : localizedCategoryName(l10n, category),
  );
}
