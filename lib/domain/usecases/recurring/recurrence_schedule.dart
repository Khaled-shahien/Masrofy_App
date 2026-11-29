import '../../entities/recurring_payment.dart';

/// Pure date math for recurring payments. All dates are local calendar
/// dates (time stripped) and computed with calendar arithmetic, so DST
/// changes never shift a due date (AUDIT B12).
abstract final class RecurrenceSchedule {
  /// Safety cap for one enumeration.
  static const maxOccurrences = 1000;

  /// The [index]-th due date (0-based), ignoring end date and limit.
  static DateTime occurrenceAt(RecurringPayment rule, int index) {
    final start = dateOnly(rule.startDate);
    final step = rule.interval < 1 ? 1 : rule.interval;
    switch (rule.frequency) {
      case RecurrenceFrequency.weekly:
        return DateTime(start.year, start.month, start.day + 7 * step * index);
      case RecurrenceFrequency.monthly:
        return _clampedDate(start.year, start.month + step * index, start.day);
      case RecurrenceFrequency.yearly:
        return _clampedDate(start.year + step * index, start.month, start.day);
    }
  }

  /// Due dates from the start up to and including [until], honoring the
  /// end date and occurrence limit.
  static List<DateTime> occurrencesUntil(
    RecurringPayment rule,
    DateTime until,
  ) {
    final last = dateOnly(until);
    final result = <DateTime>[];
    for (var index = 0; index < maxOccurrences; index++) {
      final limit = rule.occurrenceLimit;
      if (limit != null && index >= limit) {
        break;
      }
      final date = occurrenceAt(rule, index);
      final end = rule.endDate;
      if (date.isAfter(last) || (end != null && date.isAfter(dateOnly(end)))) {
        break;
      }
      result.add(date);
    }
    return result;
  }

  /// The earliest due date that is neither paid nor skipped, or `null` when
  /// the schedule has ended. [isPaid] tells whether a date was recorded.
  static DateTime? nextOpenOccurrence(
    RecurringPayment rule, {
    required bool Function(DateTime dueDate) isPaid,
  }) {
    final skipped = rule.skippedDates.map(dateOnly).toSet();
    for (var index = 0; index < maxOccurrences; index++) {
      final limit = rule.occurrenceLimit;
      if (limit != null && index >= limit) {
        return null;
      }
      final date = occurrenceAt(rule, index);
      final end = rule.endDate;
      if (end != null && date.isAfter(dateOnly(end))) {
        return null;
      }
      if (!skipped.contains(date) && !isPaid(date)) {
        return date;
      }
    }
    return null;
  }

  /// Deterministic transaction ID for a paid occurrence: saving the same
  /// occurrence twice overwrites instead of duplicating.
  static String transactionIdFor(String ruleId, DateTime dueDate) {
    final date = dateOnly(dueDate);
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return 'rec_${ruleId}_${date.year}$month$day';
  }

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Day [day] of the given month, clamped to the month's last day
  /// (31 Jan → 28/29 Feb). [month] may overflow past 12.
  static DateTime _clampedDate(int year, int month, int day) {
    final firstOfMonth = DateTime(year, month);
    final lastDay = DateTime(firstOfMonth.year, firstOfMonth.month + 1, 0).day;
    return DateTime(
      firstOfMonth.year,
      firstOfMonth.month,
      day > lastDay ? lastDay : day,
    );
  }
}
