/// Calendar-week helpers shared by dashboard totals and reports.
library;

/// The first day of the week for a language (DECISIONS D-011): Saturday in
/// Arabic (the Egyptian convention), Monday otherwise. Returns a
/// [DateTime.monday]..[DateTime.sunday] constant.
int firstWeekdayForLanguage(String languageCode) {
  return languageCode == 'ar' ? DateTime.saturday : DateTime.monday;
}

/// Midnight at the start of the week containing [date].
///
/// Uses calendar arithmetic (`DateTime(y, m, d - n)`) rather than
/// subtracting a `Duration`, which lands on 23:00 the previous day when a
/// daylight-saving change falls inside the week.
DateTime startOfWeek(DateTime date, {int firstWeekday = DateTime.monday}) {
  final offset = (date.weekday - firstWeekday) % DateTime.daysPerWeek;
  return DateTime(date.year, date.month, date.day - offset);
}

/// Midnight at the start of the week after the one containing [date].
DateTime startOfNextWeek(DateTime date, {int firstWeekday = DateTime.monday}) {
  final start = startOfWeek(date, firstWeekday: firstWeekday);
  return DateTime(start.year, start.month, start.day + DateTime.daysPerWeek);
}

/// Whether [date] falls in the same calendar week as [now].
bool isInWeekOf(
  DateTime date,
  DateTime now, {
  int firstWeekday = DateTime.monday,
}) {
  final start = startOfWeek(now, firstWeekday: firstWeekday);
  final end = startOfNextWeek(now, firstWeekday: firstWeekday);
  return !date.isBefore(start) && date.isBefore(end);
}
