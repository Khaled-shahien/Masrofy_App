import 'package:equatable/equatable.dart';

import '../value_objects/calendar_week.dart';
import 'transaction_type.dart';

enum ReportPeriodType { today, thisWeek, thisMonth, previousMonth, custom }

/// Inclusive start and exclusive end date range for report calculations.
class ReportDateRange extends Equatable {
  const ReportDateRange({
    required this.start,
    required this.endExclusive,
  });

  final DateTime start;
  final DateTime endExclusive;

  /// Number of calendar days in the range. Computed on UTC dates so a
  /// daylight-saving change (a 23- or 25-hour day) cannot shift the count.
  int get dayCount {
    final days = _utcDay(endExclusive).difference(_utcDay(start)).inDays;
    return days <= 0 ? 1 : days;
  }

  /// Midnight of the [index]-th day of the range (calendar arithmetic).
  DateTime dayAt(int index) =>
      DateTime(start.year, start.month, start.day + index);

  /// Midnight of the last day included in the range.
  DateTime get lastDay =>
      DateTime(endExclusive.year, endExclusive.month, endExclusive.day - 1);

  /// The same number of days immediately before this range.
  ReportDateRange get previousEquivalent {
    return ReportDateRange(
      start: DateTime(start.year, start.month, start.day - dayCount),
      endExclusive: start,
    );
  }

  /// Both bounds are local midnights, so comparing [date] directly gives
  /// the same answer as comparing its calendar day, without building a
  /// new local DateTime per call (hot path for large histories).
  bool contains(DateTime date) =>
      !date.isBefore(start) && date.isBefore(endExclusive);

  @override
  List<Object?> get props => [start, endExclusive];
}

/// Immutable filter used to calculate local financial reports.
class ReportFilter extends Equatable {
  const ReportFilter({
    this.periodType = ReportPeriodType.thisMonth,
    this.customStart,
    this.customEnd,
    this.categoryId,
    this.accountId,
    this.transactionType,
  });

  final ReportPeriodType periodType;
  final DateTime? customStart;
  final DateTime? customEnd;
  final String? categoryId;
  final String? accountId;
  final TransactionType? transactionType;

  /// [firstWeekday] is a [DateTime.monday]..[DateTime.sunday] constant.
  ReportDateRange resolveDateRange(
    DateTime now, {
    int firstWeekday = DateTime.monday,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    return switch (periodType) {
      ReportPeriodType.today => ReportDateRange(
        start: today,
        endExclusive: _nextDay(today),
      ),
      ReportPeriodType.thisWeek => ReportDateRange(
        start: startOfWeek(today, firstWeekday: firstWeekday),
        endExclusive: startOfNextWeek(today, firstWeekday: firstWeekday),
      ),
      ReportPeriodType.thisMonth => _monthRange(today.year, today.month),
      ReportPeriodType.previousMonth =>
        today.month == 1
            ? _monthRange(today.year - 1, 12)
            : _monthRange(today.year, today.month - 1),
      ReportPeriodType.custom => _customRange(today, customStart, customEnd),
    };
  }

  /// The range spending in [range] is compared with.
  ///
  /// Months are compared with the calendar month before, other periods with
  /// the same number of days before. While [range] is in progress only its
  /// first [elapsedDays] count, so the 5th of a month is compared with the
  /// first five days of the last one, not with all of it.
  ReportDateRange previousRange(ReportDateRange range, {int? elapsedDays}) {
    final start = range.start;
    final full =
        periodType == ReportPeriodType.thisMonth ||
            periodType == ReportPeriodType.previousMonth
        ? ReportDateRange(
            start: DateTime(start.year, start.month - 1),
            endExclusive: start,
          )
        : range.previousEquivalent;
    if (elapsedDays == null || elapsedDays >= full.dayCount) {
      return full;
    }
    return ReportDateRange(
      start: full.start,
      endExclusive: full.dayAt(elapsedDays),
    );
  }

  ReportFilter copyWith({
    ReportPeriodType? periodType,
    DateTime? customStart,
    DateTime? customEnd,
    String? categoryId,
    String? accountId,
    TransactionType? transactionType,
    bool clearCustomRange = false,
    bool clearCategory = false,
    bool clearAccountId = false,
    bool clearTransactionType = false,
  }) {
    return ReportFilter(
      periodType: periodType ?? this.periodType,
      customStart: clearCustomRange ? null : customStart ?? this.customStart,
      customEnd: clearCustomRange ? null : customEnd ?? this.customEnd,
      categoryId: clearCategory ? null : categoryId ?? this.categoryId,
      accountId: clearAccountId ? null : accountId ?? this.accountId,
      transactionType: clearTransactionType
          ? null
          : transactionType ?? this.transactionType,
    );
  }

  @override
  List<Object?> get props => [
    periodType,
    customStart,
    customEnd,
    categoryId,
    accountId,
    transactionType,
  ];
}

DateTime _utcDay(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

DateTime _nextDay(DateTime date) =>
    DateTime(date.year, date.month, date.day + 1);

ReportDateRange _monthRange(int year, int month) {
  return ReportDateRange(
    start: DateTime(year, month),
    endExclusive: month == 12 ? DateTime(year + 1) : DateTime(year, month + 1),
  );
}

ReportDateRange _customRange(
  DateTime fallback,
  DateTime? customStart,
  DateTime? customEnd,
) {
  final fallbackStart = DateTime(fallback.year, fallback.month, fallback.day);
  final startValue = customStart == null
      ? fallbackStart
      : DateTime(customStart.year, customStart.month, customStart.day);
  final endValue = customEnd == null
      ? startValue
      : DateTime(customEnd.year, customEnd.month, customEnd.day);
  final start = startValue.isAfter(endValue) ? endValue : startValue;
  final inclusiveEnd = startValue.isAfter(endValue) ? startValue : endValue;
  return ReportDateRange(
    start: start,
    endExclusive: _nextDay(inclusiveEnd),
  );
}
