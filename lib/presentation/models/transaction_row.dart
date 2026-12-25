import '../../domain/entities/financial_transaction.dart';
import '../../domain/value_objects/money.dart';

/// What a list shows as one row: a single entry, or the parts of one split
/// purchase (DECISIONS D-043).
class TransactionRow {
  const TransactionRow(this.parts);

  /// Never empty; one entry unless this is a split purchase.
  final List<FinancialTransaction> parts;

  FinancialTransaction get first => parts.first;

  /// A split shows what the whole purchase cost, or, in a filtered list, what
  /// the parts in the list cost.
  Money get amount => Money.sum(parts.map((part) => part.amount));

  /// The categories in part order, each once.
  List<String> get categoryIds => {
    for (final part in parts) part.categoryId,
  }.toList(growable: false);
}

/// Joins the parts of a split purchase at the place of the first one and
/// keeps every other entry as it is.
List<TransactionRow> groupSplitParts(
  Iterable<FinancialTransaction> transactions,
) {
  final rows = <TransactionRow>[];
  final splits = <String, List<FinancialTransaction>>{};
  for (final transaction in transactions) {
    final group = transaction.splitGroupId;
    if (group == null) {
      rows.add(TransactionRow([transaction]));
      continue;
    }
    final parts = splits[group];
    if (parts != null) {
      parts.add(transaction);
      continue;
    }
    rows.add(TransactionRow(splits[group] = [transaction]));
  }
  for (final parts in splits.values) {
    // Newest first is the order of lists, not of a receipt.
    parts.sort((a, b) => a.id.compareTo(b.id));
  }
  return rows;
}
