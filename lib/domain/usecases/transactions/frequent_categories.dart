import '../../entities/financial_transaction.dart';
import '../../entities/transaction_type.dart';

/// Category IDs used most for [type] in the [window] before [now], most used
/// first (ties: most recent first). Offered as one-tap choices when adding a
/// transaction.
List<String> frequentCategoryIds(
  Iterable<FinancialTransaction> transactions, {
  required TransactionType type,
  required DateTime now,
  int limit = 4,
  Duration window = const Duration(days: 90),
}) {
  final since = now.subtract(window);
  final usage = <String, ({int count, DateTime last})>{};
  for (final transaction in transactions) {
    if (transaction.type != type ||
        transaction.isRefund ||
        transaction.date.isBefore(since) ||
        transaction.date.isAfter(now)) {
      continue;
    }
    final seen = usage[transaction.categoryId];
    usage[transaction.categoryId] = (
      count: (seen?.count ?? 0) + 1,
      last: seen == null || transaction.date.isAfter(seen.last)
          ? transaction.date
          : seen.last,
    );
  }
  final ids = usage.keys.toList()
    ..sort((a, b) {
      final byCount = usage[b]!.count.compareTo(usage[a]!.count);
      return byCount != 0 ? byCount : usage[b]!.last.compareTo(usage[a]!.last);
    });
  return ids.take(limit).toList(growable: false);
}
