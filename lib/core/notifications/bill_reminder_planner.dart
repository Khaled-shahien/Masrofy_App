import 'package:equatable/equatable.dart';

import '../../domain/entities/recurring_payment.dart';
import '../../domain/usecases/recurring/recurrence_schedule.dart';

/// User choices for bill reminders (device-local, not backed up).
class BillReminderSettings extends Equatable {
  const BillReminderSettings({
    this.enabled = false,
    this.daysBefore = 1,
    this.hour = 10,
  });

  /// Options offered in Settings.
  static const daysBeforeOptions = [0, 1, 3];
  static const hourOptions = [8, 10, 12, 18, 20];

  final bool enabled;

  /// 0 = on the due day.
  final int daysBefore;

  /// Local hour of day (0–23).
  final int hour;

  BillReminderSettings copyWith({bool? enabled, int? daysBefore, int? hour}) =>
      BillReminderSettings(
        enabled: enabled ?? this.enabled,
        daysBefore: daysBefore ?? this.daysBefore,
        hour: hour ?? this.hour,
      );

  @override
  List<Object?> get props => [enabled, daysBefore, hour];
}

/// One reminder the OS should hold.
class PlannedBillReminder extends Equatable {
  const PlannedBillReminder({
    required this.rule,
    required this.dueDate,
    required this.fireAt,
  });

  final RecurringPayment rule;
  final DateTime dueDate;

  /// Local wall-clock time.
  final DateTime fireAt;

  @override
  List<Object?> get props => [rule.id, dueDate, fireAt];
}

/// Pure planning of bill reminders: no plugin calls, no clock reads.
abstract final class BillReminderPlanner {
  /// Headroom under iOS's silent 64 pending-notification cap.
  static const budget = 50;

  /// Upcoming occurrences planned per bill (refilled on every sync).
  static const perRule = 3;

  /// The nearest [budget] reminders for open (unpaid, unskipped) future
  /// occurrences of active bills, ascending. A reminder whose time already
  /// passed is dropped — the app itself shows overdue bills.
  static List<PlannedBillReminder> plan({
    required Iterable<RecurringPayment> rules,
    required Set<String> transactionIds,
    required BillReminderSettings settings,
    required DateTime now,
  }) {
    if (!settings.enabled) {
      return const [];
    }
    final planned = <PlannedBillReminder>[];
    for (final rule in rules) {
      if (rule.isPaused) {
        continue;
      }
      final skipped = rule.skippedDates
          .map(RecurrenceSchedule.dateOnly)
          .toSet();
      var found = 0;
      for (
        var index = 0;
        index < RecurrenceSchedule.maxOccurrences && found < perRule;
        index++
      ) {
        final limit = rule.occurrenceLimit;
        if (limit != null && index >= limit) {
          break;
        }
        final due = RecurrenceSchedule.occurrenceAt(rule, index);
        final end = rule.endDate;
        if (end != null && due.isAfter(RecurrenceSchedule.dateOnly(end))) {
          break;
        }
        final paid = transactionIds.contains(
          RecurrenceSchedule.transactionIdFor(rule.id, due),
        );
        if (paid || skipped.contains(due)) {
          continue;
        }
        // Calendar arithmetic: DST never moves the reminder hour.
        final fireAt = DateTime(
          due.year,
          due.month,
          due.day - settings.daysBefore,
          settings.hour,
        );
        if (!fireAt.isAfter(now)) {
          continue; // overdue or already past: the app shows it instead
        }
        planned.add(
          PlannedBillReminder(rule: rule, dueDate: due, fireAt: fireAt),
        );
        found++;
      }
    }
    planned.sort((a, b) => a.fireAt.compareTo(b.fireAt));
    return planned.take(budget).toList(growable: false);
  }

  /// Stable 31-bit ID from the rule, due date, fire time and visible
  /// content: an edit produces a new ID (old one cancelled), an unchanged
  /// reminder keeps its ID (reconcile is a no-op). FNV-1a.
  static int notificationId(PlannedBillReminder reminder, String content) {
    final key =
        '${reminder.rule.id}|${_stamp(reminder.dueDate)}|'
        '${_stamp(reminder.fireAt)}T${reminder.fireAt.hour}|$content';
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash & 0x7FFFFFFF;
  }

  static String _stamp(DateTime d) => '${d.year}-${d.month}-${d.day}';
}
