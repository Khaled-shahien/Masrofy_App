// The ONLY file that imports flutter_local_notifications / timezone
// plugins (local-notifications rule: one adapter behind a port).
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../diagnostics/app_logger.dart';
import 'notification_gateway.dart';

/// [NotificationGateway] over flutter_local_notifications.
///
/// Uses inexact, Doze-piercing alarms: no SCHEDULE_EXACT_ALARM or
/// USE_EXACT_ALARM permission is needed, and a bill reminder a few minutes
/// late is fine.
class FlnNotificationGateway
    implements NotificationGateway, NotificationPermissions {
  FlnNotificationGateway({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const _channelId = 'bill_reminders';
  static const _budgetChannelId = 'budget_alerts';
  static const _dailyChannelId = 'daily_reminder';

  /// Sets the local time zone (the timezone package defaults to UTC) and
  /// registers the tap handler. [onTap] receives the serializable payload.
  /// Returns the payload that launched the app, if any.
  Future<String?> initialize({
    required String channelName,
    required void Function(String? payload) onTap,
    String? budgetChannelName,
    String? dailyChannelName,
  }) async {
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } on Object catch (error, stackTrace) {
      // Fall back to Cairo, the app's market, rather than UTC.
      AppLogger.instance.error(
        'reminders',
        error,
        stackTrace: stackTrace,
        context: 'time zone lookup failed',
      );
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    }
    _channelName = channelName;
    _budgetChannelName = budgetChannelName ?? _budgetChannelName;
    _dailyChannelName = dailyChannelName ?? _dailyChannelName;
    await _plugin.initialize(
      settings: const InitializationSettings(
        // Also listed in res/raw/keep.xml, or release builds drop it.
        android: AndroidInitializationSettings('ic_notification'),
        // Permission is requested only when the user enables reminders.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) => onTap(response.payload),
    );
    _initialized = true;
    final launch = await _plugin.getNotificationAppLaunchDetails();
    return launch?.didNotificationLaunchApp ?? false
        ? launch!.notificationResponse?.payload
        : null;
  }

  String _channelName = 'Bill reminders';
  String _budgetChannelName = 'Budget alerts';
  String _dailyChannelName = 'Daily reminder';

  @override
  Future<void> show(InstantNotification notification) async {
    if (!_initialized) {
      return;
    }
    await _plugin.show(
      id: notification.id,
      title: notification.title,
      body: notification.body,
      payload: notification.payload,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _budgetChannelId,
          _budgetChannelName,
          // Lock screens show only that a notification exists.
          visibility: NotificationVisibility.private,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  @override
  Future<bool> request() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true) ??
          false;
    }
    return false;
  }

  @override
  Future<void> schedule(ScheduledNotification notification) async {
    if (!_initialized) {
      return;
    }
    final at = notification.fireAt;
    final (channelId, channelName) = switch (notification.channel) {
      ReminderChannel.bills => (_channelId, _channelName),
      ReminderChannel.daily => (_dailyChannelId, _dailyChannelName),
    };
    await _plugin.zonedSchedule(
      id: notification.id,
      scheduledDate: tz.TZDateTime(
        tz.local,
        at.year,
        at.month,
        at.day,
        at.hour,
        at.minute,
      ),
      title: notification.title,
      body: notification.body,
      payload: notification.payload,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          // Lock screens show only that a notification exists.
          visibility: NotificationVisibility.private,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  @override
  Future<void> cancel(int id) async {
    if (_initialized) {
      await _plugin.cancel(id: id);
    }
  }

  @override
  Future<void> cancelAll() async {
    if (_initialized) {
      await _plugin.cancelAllPendingNotifications();
    }
  }

  @override
  Future<Set<int>> pendingIds() async {
    if (!_initialized) {
      return const {};
    }
    final pending = await _plugin.pendingNotificationRequests();
    return {for (final request in pending) request.id};
  }
}
