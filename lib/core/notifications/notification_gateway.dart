import 'package:equatable/equatable.dart';

/// What a scheduled notification is about. Each kind can be turned off on
/// its own in the phone's settings.
enum ReminderChannel { bills, daily }

/// A stable 31-bit notification ID for [key] (FNV-1a): the same reminder
/// keeps its ID, an edited one gets another.
int stableNotificationId(String key) {
  var hash = 0x811c9dc5;
  for (final unit in key.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return hash & 0x7FFFFFFF;
}

/// A notification to show at a local wall-clock time.
///
/// [fireAt] is interpreted in the device's time zone when scheduled (its
/// year/month/day/hour/minute fields), never as a UTC instant, so a bill
/// reminder at 10:00 stays at 10:00 across Egypt's DST changes.
class ScheduledNotification extends Equatable {
  const ScheduledNotification({
    required this.id,
    required this.fireAt,
    required this.title,
    required this.body,
    required this.payload,
    this.channel = ReminderChannel.bills,
  });

  /// Deterministic: changes whenever the time or the content changes.
  final int id;
  final DateTime fireAt;
  final String title;
  final String body;

  /// Serializable route hint for taps, e.g. `bills`.
  final String payload;
  final ReminderChannel channel;

  @override
  List<Object?> get props => [id, fireAt, title, body, payload, channel];
}

/// A notification to show now (budget alerts).
class InstantNotification extends Equatable {
  const InstantNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;
  final String payload;

  @override
  List<Object?> get props => [id, title, body, payload];
}

/// The only boundary to the OS notification plugin. The pending set is a
/// disposable cache; the local database is the source of truth.
abstract interface class NotificationGateway {
  Future<void> schedule(ScheduledNotification notification);

  /// Shows [notification] immediately. It is never pending, so the bill
  /// reconcile (which compares pending IDs) leaves it alone.
  Future<void> show(InstantNotification notification);

  Future<void> cancel(int id);

  Future<void> cancelAll();

  /// IDs of notifications currently pending in the OS.
  Future<Set<int>> pendingIds();
}

/// Asks the OS for permission to post notifications.
abstract interface class NotificationPermissions {
  /// Returns whether notifications may be shown, prompting if needed.
  Future<bool> request();
}
