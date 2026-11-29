import 'category.dart';
import 'transaction_type.dart';

/// Human-readable labels for Excel/PDF exports, supplied by the UI layer
/// from the active localization (AUDIT L-5). Exports are reports for people,
/// so they use the app language; backups stay machine-readable.
class ExportLabels {
  const ExportLabels({
    required this.date,
    required this.type,
    required this.category,
    required this.amount,
    required this.account,
    required this.person,
    required this.note,
    required this.metric,
    required this.value,
    required this.income,
    required this.expenses,
    required this.net,
    required this.transactionCount,
    required this.dailyAverage,
    required this.categories,
    required this.typeName,
    required this.accountName,
    required this.categoryName,
    this.refund = 'Refund',
  });

  /// English labels, used when no localization is available (tests, tools).
  factory ExportLabels.english() {
    return ExportLabels(
      date: 'Date',
      type: 'Type',
      category: 'Category',
      amount: 'Amount',
      account: 'Account',
      person: 'Person',
      note: 'Note',
      metric: 'Metric',
      value: 'Value',
      income: 'Income',
      expenses: 'Expenses',
      net: 'Net',
      transactionCount: 'Transactions',
      dailyAverage: 'Daily average',
      categories: 'Categories',
      typeName: (type) => switch (type) {
        TransactionType.income => 'Income',
        TransactionType.expense => 'Expense',
      },
      accountName: (accountId) => accountId,
      categoryName: (category, id) => category?.name ?? id,
    );
  }

  final String date;
  final String type;
  final String category;
  final String amount;
  final String account;
  final String person;
  final String note;
  final String metric;
  final String value;
  final String income;
  final String expenses;
  final String net;
  final String transactionCount;
  final String dailyAverage;
  final String categories;
  final String Function(TransactionType type) typeName;

  /// Type label for refunds (expenses given back).
  final String refund;

  /// Display name for an account ID.
  final String Function(String accountId) accountName;

  /// Display name for a category; [id] is used when it no longer exists.
  final String Function(Category? category, String id) categoryName;
}
