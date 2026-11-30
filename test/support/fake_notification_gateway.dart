import 'package:masrofy/core/notifications/notification_gateway.dart';

/// In-memory OS notification cache for off-device tests.
class FakeNotificationGateway
    implements NotificationGateway, NotificationPermissions {
  FakeNotificationGateway({this.grant = true});

  final Map<int, ScheduledNotification> pending = {};
  final List<InstantNotification> shown = [];
  final List<String> calls = [];
  bool grant;
  int permissionRequests = 0;

  @override
  Future<void> schedule(ScheduledNotification notification) async {
    calls.add('schedule:${notification.id}');
    pending[notification.id] = notification;
  }

  @override
  Future<void> show(InstantNotification notification) async {
    calls.add('show:${notification.id}');
    shown.add(notification);
  }

  @override
  Future<void> cancel(int id) async {
    calls.add('cancel:$id');
    pending.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    calls.add('cancelAll');
    pending.clear();
  }

  @override
  Future<Set<int>> pendingIds() async => pending.keys.toSet();

  @override
  Future<bool> request() async {
    permissionRequests++;
    return grant;
  }
}
