import '../../../core/text/fold_text.dart';
import '../../entities/financial_transaction.dart';

/// Entries recorded at least twice in the [window] before [now] with the
/// same note, category and amount, most repeated first (ties: latest first).
/// The latest of each is returned, ready to be copied to today.
///
/// Bills, splits and refunds are left out: bills repeat on their own, and
/// the other two are never copied as they are.
List<FinancialTransaction> frequentEntries(
  Iterable<FinancialTransaction> transactions, {
  required DateTime now,
  int limit = 3,
  Duration window = const Duration(days: 60),
}) {
  final since = now.subtract(window);
  final groups = <Object, ({int count, FinancialTransaction latest})>{};
  for (final transaction in transactions) {
    final note = transaction.note?.trim() ?? '';
    if (note.isEmpty ||
        transaction.isSplit ||
        transaction.isRefund ||
        transaction.recurringId != null ||
        transaction.date.isBefore(since) ||
        transaction.date.isAfter(now)) {
      continue;
    }
    final key = (
      foldText(note),
      transaction.type,
      transaction.categoryId,
      transaction.amount,
    );
    final group = groups[key];
    groups[key] = (
      count: (group?.count ?? 0) + 1,
      latest: group == null || transaction.date.isAfter(group.latest.date)
          ? transaction
          : group.latest,
    );
  }
  final repeated = groups.values.where((g) => g.count > 1).toList()
    ..sort((a, b) {
      final byCount = b.count.compareTo(a.count);
      return byCount != 0 ? byCount : b.latest.date.compareTo(a.latest.date);
    });
  // One suggestion per wording: the same ride at three prices is one habit.
  final seen = <String>{};
  return [
    for (final group in repeated)
      if (seen.add(foldText(group.latest.note!.trim()))) group.latest,
  ].take(limit).toList(growable: false);
}
