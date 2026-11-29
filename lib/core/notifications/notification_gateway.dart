import 'package:equatable/equatable.dart';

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
  });

  /// Deterministic: changes whenever the time or the content changes.
  final int id;
  final DateTime fireAt;
  final String title;
  final String body;

  /// Serializable route hint for taps, e.g. `bills`.
  final String payload;

  @override
  List<Object?> get props => [id, fireAt, title, body, payload];
}

/// The only boundary to the OS notification plugin. The pending set is a
/// disposable cache; the local database is the source of truth.
abstract interface class NotificationGateway {
  Future<void> schedule(ScheduledNotification notification);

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
