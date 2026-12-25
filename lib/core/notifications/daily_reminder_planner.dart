import 'package:equatable/equatable.dart';

/// User choices for the daily "write it down" reminder (device-local, not
/// backed up). Off by default.
class DailyReminderSettings extends Equatable {
  const DailyReminderSettings({this.enabled = false, this.hour = 21});

  /// Options offered in Settings: evening hours, when the day can be
  /// remembered, plus the afternoon.
  static const hourOptions = [15, 18, 20, 21, 22];

  final bool enabled;

  /// Local hour of day (0–23).
  final int hour;

  DailyReminderSettings copyWith({bool? enabled, int? hour}) =>
      DailyReminderSettings(
        enabled: enabled ?? this.enabled,
        hour: hour ?? this.hour,
      );

  @override
  List<Object?> get props => [enabled, hour];
}

/// Days planned ahead. Every opening of the app refills them, so someone
/// who stopped using the app hears about it for a week, not for ever.
const dailyReminderDays = 7;

/// When to remind: once a day at the chosen hour, but not on a day when
/// something was already recorded ([lastRecordedAt]).
List<DateTime> planDailyReminders({
  required DailyReminderSettings settings,
  required DateTime? lastRecordedAt,
  required DateTime now,
}) {
  if (!settings.enabled) {
    return const [];
  }
  final recordedToday =
      lastRecordedAt != null &&
      lastRecordedAt.year == now.year &&
      lastRecordedAt.month == now.month &&
      lastRecordedAt.day == now.day;
  return [
    for (var day = recordedToday ? 1 : 0; day < dailyReminderDays; day++)
      // Calendar arithmetic: DST never moves the reminder hour.
      if (DateTime(now.year, now.month, now.day + day, settings.hour)
          case final fireAt when fireAt.isAfter(now))
        fireAt,
  ];
}
