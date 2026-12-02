import 'package:equatable/equatable.dart';

import '../../entities/financial_transaction.dart';
import '../../entities/transaction_type.dart';
import '../../value_objects/calendar_week.dart';
import '../../value_objects/money.dart';

/// What an insight says (DECISIONS D-040). Text is built by the UI.
enum InsightKind {
  /// A category's spending is well above the same days last month.
  categoryUp,

  /// Total spending so far this month is well above last month's pace.
  paceUp,

  /// The biggest spending category this week.
  topCategoryWeek,

  /// A category's spending is well below the same days last month.
  categoryDown,

  /// Total spending is well below last month's pace.
  paceDown,

  /// Days this month (before today) with no spending.
  noSpendDays,
}

class SpendingInsight extends Equatable {
  const SpendingInsight({
    required this.kind,
    this.categoryId,
    this.percent,
    this.amount,
    this.count,
  });

  final InsightKind kind;
  final String? categoryId;

  /// Whole-number change, always positive (direction is in [kind]).
  final int? percent;

  /// This period's spending (category or total), for display.
  final Money? amount;

  /// Days for [InsightKind.noSpendDays].
  final int? count;

  @override
  List<Object?> get props => [kind, categoryId, percent, amount, count];
}

/// Thresholds that keep insights meaningful rather than noisy.
abstract final class InsightRules {
  /// A comparison needs at least this much spending last month.
  static const minBaseline = Money.minor(10000); // 100 EGP

  /// Total-pace comparisons need a larger baseline.
  static const minTotalBaseline = Money.minor(20000); // 200 EGP

  /// Smallest change worth mentioning for one category.
  static const categoryChangePercent = 30;

  /// Smallest change worth mentioning for total spending.
  static const paceChangePercent = 15;

  /// Pace and category comparisons wait until this day of the month.
  static const minDayOfMonth = 3;

  /// "No-spend days" is mentioned from this many days.
  static const minNoSpendDays = 3;

  /// Most insights shown at once.
  static const maxShown = 3;
}

/// Builds up to [InsightRules.maxShown] insights. Pure and exact (money in
/// piasters; refunds lower spending as everywhere else).
///
/// Month comparisons are like for like: the 1st to today this month
/// against the same days last month (clamped to its length), so mid-month
/// totals are never compared with a whole month.
List<SpendingInsight> buildSpendingInsights({
  required Iterable<FinancialTransaction> transactions,
  required DateTime now,
  int firstWeekday = DateTime.monday,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final tomorrow = DateTime(today.year, today.month, today.day + 1);
  final monthStart = DateTime(today.year, today.month);
  final previousStart = DateTime(today.year, today.month - 1);
  final previousLength = DateTime(today.year, today.month, 0).day;
  final previousEnd = DateTime(
    previousStart.year,
    previousStart.month,
    (today.day < previousLength ? today.day : previousLength) + 1,
  );
  final weekStart = startOfWeek(today, firstWeekday: firstWeekday);
  final earliest = weekStart.isBefore(previousStart)
      ? weekStart
      : previousStart;

  final current = <String, Money>{};
  final previous = <String, Money>{};
  final week = <String, Money>{};
  final spendDays = <int>{};
  var weekCount = 0;

  bool inRange(DateTime date, DateTime from, DateTime to) =>
      !date.isBefore(from) && date.isBefore(to);

  for (final transaction in transactions) {
    if (transaction.type != TransactionType.expense) {
      continue;
    }
    // Most of a long history is older than every window: skip it before
    // building a local date (the costly part on large histories).
    if (transaction.date.isBefore(earliest) ||
        !transaction.date.isBefore(tomorrow)) {
      continue;
    }
    final date = DateTime(
      transaction.date.year,
      transaction.date.month,
      transaction.date.day,
    );
    final effect = transaction.expenseEffect;
    final category = transaction.categoryId;
    if (inRange(date, monthStart, tomorrow)) {
      current[category] = (current[category] ?? Money.zero) + effect;
      if (!transaction.isRefund) {
        spendDays.add(date.day);
      }
    } else if (inRange(date, previousStart, previousEnd)) {
      previous[category] = (previous[category] ?? Money.zero) + effect;
    }
    if (inRange(date, weekStart, tomorrow)) {
      week[category] = (week[category] ?? Money.zero) + effect;
      if (!transaction.isRefund) {
        weekCount++;
      }
    }
  }

  final insights = <SpendingInsight>[];
  final comparable = today.day >= InsightRules.minDayOfMonth;

  // Category changes: the largest move in each direction.
  SpendingInsight? up;
  SpendingInsight? down;
  var upDelta = Money.zero;
  var downDelta = Money.zero;
  if (comparable) {
    for (final entry in previous.entries) {
      final before = entry.value;
      if (before < InsightRules.minBaseline) {
        continue;
      }
      final now = current[entry.key] ?? Money.zero;
      final delta = now - before;
      final percent = _percent(delta.abs(), before);
      if (percent < InsightRules.categoryChangePercent) {
        continue;
      }
      if (delta.isPositive && delta > upDelta) {
        upDelta = delta;
        up = SpendingInsight(
          kind: InsightKind.categoryUp,
          categoryId: entry.key,
          percent: percent,
          amount: now,
        );
      } else if (delta.isNegative && delta.abs() > downDelta) {
        downDelta = delta.abs();
        down = SpendingInsight(
          kind: InsightKind.categoryDown,
          categoryId: entry.key,
          percent: percent,
          amount: now.isNegative ? Money.zero : now,
        );
      }
    }
  }

  // Total pace.
  SpendingInsight? pace;
  if (comparable) {
    final before = Money.sum(previous.values);
    final now = Money.sum(current.values);
    if (before >= InsightRules.minTotalBaseline) {
      final delta = now - before;
      final percent = _percent(delta.abs(), before);
      if (percent >= InsightRules.paceChangePercent && !delta.isZero) {
        pace = SpendingInsight(
          kind: delta.isPositive ? InsightKind.paceUp : InsightKind.paceDown,
          percent: percent,
          amount: now.isNegative ? Money.zero : now,
        );
      }
    }
  }

  // Top category this week (needs a little activity to mean something).
  SpendingInsight? top;
  if (weekCount >= 2) {
    MapEntry<String, Money>? best;
    for (final entry in week.entries) {
      if (entry.value.isPositive &&
          (best == null || entry.value > best.value)) {
        best = entry;
      }
    }
    if (best != null) {
      top = SpendingInsight(
        kind: InsightKind.topCategoryWeek,
        categoryId: best.key,
        amount: best.value,
      );
    }
  }

  // No-spend days before today, counted only since the user started
  // recording (a new user is not praised for days before installing).
  SpendingInsight? quiet;
  DateTime? first;
  for (final transaction in transactions) {
    final date = transaction.date;
    if (first == null || date.isBefore(first)) {
      first = date;
    }
  }
  if (first != null) {
    final firstDay = first.isBefore(monthStart) ? 1 : first.day;
    final days = [
      for (var day = firstDay; day < today.day; day++)
        if (!spendDays.contains(day)) day,
    ].length;
    if (days >= InsightRules.minNoSpendDays) {
      quiet = SpendingInsight(kind: InsightKind.noSpendDays, count: days);
    }
  }

  for (final insight in [
    up,
    if (pace?.kind == InsightKind.paceUp) pace,
    top,
    down,
    if (pace?.kind == InsightKind.paceDown) pace,
    quiet,
  ]) {
    if (insight != null && insights.length < InsightRules.maxShown) {
      insights.add(insight);
    }
  }
  return insights;
}

/// `part / whole` as a whole percentage, rounded half up; exact integers.
int _percent(Money part, Money whole) =>
    (part.minorUnits * 100 + whole.minorUnits ~/ 2) ~/ whole.minorUnits;
