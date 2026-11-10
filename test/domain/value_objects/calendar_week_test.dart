import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/report_filter.dart';
import 'package:masrofy/domain/value_objects/calendar_week.dart';

void main() {
  // 2026-11-10 is a Tuesday.
  final tuesday = DateTime(2026, 11, 10, 15, 30);

  test('Arabic weeks start on Saturday, English on Monday', () {
    expect(firstWeekdayForLanguage('ar'), DateTime.saturday);
    expect(firstWeekdayForLanguage('en'), DateTime.monday);

    expect(startOfWeek(tuesday), DateTime(2026, 11, 9));
    expect(
      startOfWeek(tuesday, firstWeekday: DateTime.saturday),
      DateTime(2026, 11, 7),
    );
    expect(
      startOfNextWeek(tuesday, firstWeekday: DateTime.saturday),
      DateTime(2026, 11, 14),
    );
  });

  test('a Saturday belongs to the new Arabic week but the old English one', () {
    final saturday = DateTime(2026, 11, 14, 10);
    final friday = DateTime(2026, 11, 13, 10);

    expect(
      isInWeekOf(saturday, saturday, firstWeekday: DateTime.saturday),
      isTrue,
    );
    expect(
      isInWeekOf(friday, saturday, firstWeekday: DateTime.saturday),
      isFalse,
    );
    expect(isInWeekOf(friday, saturday), isTrue);
  });

  test('week boundaries are always local midnight', () {
    for (var day = 0; day < 400; day++) {
      final date = DateTime(2026, 1, 1 + day, 12);
      final start = startOfWeek(date, firstWeekday: DateTime.saturday);
      expect(start, DateTime(start.year, start.month, start.day));
      expect(start.weekday, DateTime.saturday);
    }
  });

  test('report ranges count calendar days and step by calendar day', () {
    // April 2026 contains Egypt's daylight-saving change.
    final april = const ReportFilter(
      periodType: ReportPeriodType.previousMonth,
    ).resolveDateRange(DateTime(2026, 5, 15));

    expect(april.start, DateTime(2026, 4));
    expect(april.dayCount, 30);
    expect(april.lastDay, DateTime(2026, 4, 30));
    for (var index = 0; index < april.dayCount; index++) {
      // Same value the report uses as the per-day key, even on a day whose
      // midnight does not exist (Egypt springs forward at 00:00).
      final day = april.dayAt(index);
      expect(day, DateTime(2026, 4, index + 1));
      expect(day.day, index + 1);
    }
    expect(april.previousEquivalent.start, DateTime(2026, 3, 2));
    expect(april.previousEquivalent.endExclusive, DateTime(2026, 4));
  });

  test('this-week report range follows the first weekday', () {
    final range = const ReportFilter(
      periodType: ReportPeriodType.thisWeek,
    ).resolveDateRange(tuesday, firstWeekday: DateTime.saturday);

    expect(range.start, DateTime(2026, 11, 7));
    expect(range.endExclusive, DateTime(2026, 11, 14));
    expect(range.dayCount, 7);
  });
}
