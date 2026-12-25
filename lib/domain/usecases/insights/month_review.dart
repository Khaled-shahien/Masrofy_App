import 'package:equatable/equatable.dart';

import '../../entities/financial_transaction.dart';
import '../../entities/transaction_type.dart';
import '../../value_objects/money.dart';
import 'spending_insights.dart';

/// Spending in one category, with the month before for comparison.
class CategoryMonth extends Equatable {
  const CategoryMonth({
    required this.categoryId,
    required this.spent,
    required this.before,
  });

  final String categoryId;
  final Money spent;
  final Money before;

  /// Positive when more was spent than the month before.
  Money get change => spent - before;

  @override
  List<Object?> get props => [categoryId, spent, before];
}

/// What happened in one month, for a short recap.
class MonthReview extends Equatable {
  const MonthReview({
    required this.month,
    required this.spent,
    required this.income,
    required this.spentBefore,
    required this.entryCount,
    required this.topCategories,
    required this.noSpendDays,
    this.biggestExpense,
    this.biggestDay,
    this.biggestDaySpent = Money.zero,
    this.mostRisen,
    this.mostFallen,
  });

  /// First day of the month.
  final DateTime month;
  final Money spent;
  final Money income;

  /// The whole month before; `null` when nothing was recorded in it.
  final Money? spentBefore;
  final int entryCount;

  /// Largest first, at most [monthReviewTopCategories].
  final List<CategoryMonth> topCategories;
  final FinancialTransaction? biggestExpense;
  final DateTime? biggestDay;
  final Money biggestDaySpent;
  final int noSpendDays;

  /// The categories that changed most against the month before, when the
  /// change is worth mentioning ([InsightRules]).
  final CategoryMonth? mostRisen;
  final CategoryMonth? mostFallen;

  Money get left => income - spent;

  @override
  List<Object?> get props => [
    month,
    spent,
    income,
    spentBefore,
    entryCount,
    topCategories,
    biggestExpense,
    biggestDay,
    biggestDaySpent,
    noSpendDays,
    mostRisen,
    mostFallen,
  ];
}

const monthReviewTopCategories = 3;

/// A recap needs a few entries, or it only repeats them.
const monthReviewMinimumEntries = 5;

/// Reviews the month that contains [month], or returns `null` when it has
/// too few entries. Refunds lower spending, as everywhere else.
MonthReview? buildMonthReview({
  required Iterable<FinancialTransaction> transactions,
  required DateTime month,
}) {
  final start = DateTime(month.year, month.month);
  final end = DateTime(month.year, month.month + 1);
  final startBefore = DateTime(month.year, month.month - 1);

  final spentBy = <String, Money>{};
  final spentByBefore = <String, Money>{};
  final byDay = <DateTime, Money>{};
  var income = Money.zero;
  var entries = 0;
  var hasBefore = false;
  FinancialTransaction? biggest;

  for (final transaction in transactions) {
    final date = transaction.date;
    if (date.isBefore(startBefore) || !date.isBefore(end)) {
      continue;
    }
    final effect = transaction.expenseEffect;
    final isExpense = transaction.type == TransactionType.expense;
    if (date.isBefore(start)) {
      hasBefore = true;
      if (isExpense) {
        spentByBefore.update(
          transaction.categoryId,
          (sum) => sum + effect,
          ifAbsent: () => effect,
        );
      }
      continue;
    }
    entries++;
    if (!isExpense) {
      income += transaction.balanceEffect;
      continue;
    }
    spentBy.update(
      transaction.categoryId,
      (sum) => sum + effect,
      ifAbsent: () => effect,
    );
    byDay.update(
      DateTime(date.year, date.month, date.day),
      (sum) => sum + effect,
      ifAbsent: () => effect,
    );
    if (!transaction.isRefund &&
        (biggest == null || transaction.amount > biggest.amount)) {
      biggest = transaction;
    }
  }
  if (entries < monthReviewMinimumEntries) {
    return null;
  }

  final categories = [
    for (final id in {...spentBy.keys, ...spentByBefore.keys})
      CategoryMonth(
        categoryId: id,
        spent: spentBy[id] ?? Money.zero,
        before: spentByBefore[id] ?? Money.zero,
      ),
  ]..sort((a, b) => b.spent.compareTo(a.spent));

  CategoryMonth? risen;
  CategoryMonth? fallen;
  for (final category in categories) {
    // A category new this month has nothing to be compared with.
    if (category.before < InsightRules.minBaseline ||
        category.change.abs().ratioTo(category.before) * 100 <
            InsightRules.categoryChangePercent) {
      continue;
    }
    if (category.change.isPositive &&
        (risen == null || category.change > risen.change)) {
      risen = category;
    }
    if (category.change.isNegative &&
        (fallen == null || category.change < fallen.change)) {
      fallen = category;
    }
  }

  MapEntry<DateTime, Money>? biggestDay;
  var spendDays = 0;
  for (final day in byDay.entries) {
    if (!day.value.isPositive) {
      continue;
    }
    spendDays++;
    if (biggestDay == null || day.value > biggestDay.value) {
      biggestDay = day;
    }
  }

  return MonthReview(
    month: start,
    spent: Money.sum(spentBy.values),
    income: income,
    spentBefore: hasBefore ? Money.sum(spentByBefore.values) : null,
    entryCount: entries,
    topCategories: List.unmodifiable(
      categories
          .where((category) => category.spent.isPositive)
          .take(monthReviewTopCategories),
    ),
    biggestExpense: biggest,
    biggestDay: biggestDay?.key,
    biggestDaySpent: biggestDay?.value ?? Money.zero,
    noSpendDays: DateTime(month.year, month.month + 1, 0).day - spendDays,
    mostRisen: risen,
    mostFallen: fallen,
  );
}
