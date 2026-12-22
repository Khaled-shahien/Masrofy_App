import '../../domain/value_objects/calendar_week.dart';

typedef DayRange = ({DateTime start, DateTime end});

/// Whole-day ranges offered as shortcuts; both ends are included.
({DayRange thisWeek, DayRange thisMonth, DayRange lastMonth}) datePresets(
  DateTime now, {
  required int firstWeekday,
}) {
  final weekStart = startOfWeek(now, firstWeekday: firstWeekday);
  return (
    thisWeek: (
      start: weekStart,
      end: DateTime(weekStart.year, weekStart.month, weekStart.day + 6),
    ),
    thisMonth: (
      start: DateTime(now.year, now.month),
      end: DateTime(now.year, now.month + 1, 0),
    ),
    lastMonth: (
      start: DateTime(now.year, now.month - 1),
      end: DateTime(now.year, now.month, 0),
    ),
  );
}
