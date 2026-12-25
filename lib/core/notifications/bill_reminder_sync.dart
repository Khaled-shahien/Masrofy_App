import '../../domain/entities/financial_transaction.dart';
import '../../domain/entities/recurring_payment.dart';
import '../../domain/usecases/debts/circle_schedule.dart';
import '../diagnostics/app_logger.dart';
import 'bill_reminder_planner.dart';
import 'daily_reminder_planner.dart';
import 'notification_gateway.dart';
import 'reminder_settings_store.dart';

/// Localized notification text for one reminder. [showName] is false when
/// the user hides amounts or uses app lock: the lock screen then shows no
/// bill names. Amounts are never included.
typedef BillReminderText =
    ({String title, String body}) Function(
      PlannedBillReminder reminder, {
      required bool showName,
    });

/// The single reconcile entrypoint for scheduled reminders: bills and the
/// daily one. Every trigger (app start, resume, bill/payment changes,
/// settings, restore) calls [sync]; nothing else schedules or cancels
/// notifications.
class BillReminderSync {
  BillReminderSync({
    required NotificationGateway gateway,
    required ReminderSettingsStore settings,
    required Future<List<RecurringPayment>> Function() rules,
    required Future<List<FinancialTransaction>> Function() transactions,
    required Future<bool> Function() hideNames,
    required BillReminderText text,
    required ({String title, String body}) Function() dailyText,
    DateTime Function()? now,
  }) : _gateway = gateway,
       _settings = settings,
       _rules = rules,
       _transactions = transactions,
       _hideNames = hideNames,
       _text = text,
       _dailyText = dailyText,
       _now = now ?? DateTime.now;

  final NotificationGateway _gateway;
  final ReminderSettingsStore _settings;
  final Future<List<RecurringPayment>> Function() _rules;
  final Future<List<FinancialTransaction>> Function() _transactions;
  final Future<bool> Function() _hideNames;
  final BillReminderText _text;
  final ({String title, String body}) Function() _dailyText;
  final DateTime Function() _now;

  Future<void>? _running;
  bool _again = false;

  /// Reconciles OS reminders with the data. Concurrent calls coalesce into
  /// one extra run, so a burst of changes never interleaves cancel/schedule.
  Future<void> sync() async {
    if (_running != null) {
      _again = true;
      return _running;
    }
    try {
      do {
        _again = false;
        _running = _syncOnce();
        await _running;
      } while (_again);
    } finally {
      _running = null;
    }
  }

  Future<void> _syncOnce() async {
    try {
      final desired = await desiredNotifications();
      final desiredIds = {for (final n in desired) n.id};
      final current = await _gateway.pendingIds();
      for (final id in current) {
        if (!desiredIds.contains(id)) {
          await _gateway.cancel(id);
        }
      }
      for (final notification in desired) {
        if (!current.contains(notification.id)) {
          await _gateway.schedule(notification);
        }
      }
    } on Object catch (error, stackTrace) {
      // Best effort: the next foreground sync retries.
      AppLogger.instance.error(
        'reminders',
        error,
        stackTrace: stackTrace,
        context: 'sync failed',
      );
    }
  }

  /// What the OS should hold right now (pure apart from reading data).
  Future<List<ScheduledNotification>> desiredNotifications() async => [
    ...await _desiredBills(),
    ...await _desiredDaily(),
  ];

  Future<List<ScheduledNotification>> _desiredDaily() async {
    final settings = _settings.dailyReminder;
    if (!settings.enabled) {
      return const [];
    }
    DateTime? lastRecordedAt;
    for (final transaction in await _transactions()) {
      if (lastRecordedAt == null ||
          transaction.createdAt.isAfter(lastRecordedAt)) {
        lastRecordedAt = transaction.createdAt;
      }
    }
    final text = _dailyText();
    return [
      for (final fireAt in planDailyReminders(
        settings: settings,
        lastRecordedAt: lastRecordedAt,
        now: _now(),
      ))
        ScheduledNotification(
          id: stableNotificationId(
            'daily|${fireAt.toIso8601String()}|${text.title}|${text.body}',
          ),
          fireAt: fireAt,
          title: text.title,
          body: text.body,
          payload: dailyPayload,
          channel: ReminderChannel.daily,
        ),
    ];
  }

  Future<List<ScheduledNotification>> _desiredBills() async {
    final settings = _settings.billReminders;
    if (!settings.enabled) {
      return const [];
    }
    final showName = !await _hideNames();
    final planned = BillReminderPlanner.plan(
      rules: await _rules(),
      transactionIds: {for (final t in await _transactions()) t.id},
      settings: settings,
      now: _now(),
    );
    return [
      for (final reminder in planned)
        () {
          final text = _text(reminder, showName: showName);
          return ScheduledNotification(
            id: BillReminderPlanner.notificationId(
              reminder,
              '${text.title}|${text.body}',
            ),
            fireAt: reminder.fireAt,
            title: text.title,
            body: text.body,
            payload: isCircleRule(reminder.rule)
                ? circlesPayload
                : billsPayload,
          );
        }(),
    ];
  }

  /// Tap payload that opens Plan → Bills.
  static const billsPayload = 'bills';

  /// Tap payload that opens Plan → Debts, where money circles are.
  static const circlesPayload = 'circles';

  /// Tap payload that opens the add sheet.
  static const dailyPayload = 'add';
}
