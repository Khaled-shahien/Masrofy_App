import 'dart:async';
import 'dart:convert';

import 'package:hive_ce/hive.dart';

import 'bill_reminder_planner.dart';
import 'daily_reminder_planner.dart';

/// Device-local reminder preferences. Not part of backups: notification
/// permission and delivery belong to the device, not to the data.
abstract interface class ReminderSettingsStore {
  BillReminderSettings get billReminders;

  Future<void> saveBillReminders(BillReminderSettings settings);

  DailyReminderSettings get dailyReminder;

  Future<void> saveDailyReminder(DailyReminderSettings settings);

  /// Emits after every save of either reminder.
  Stream<BillReminderSettings> watch();

  /// Budget alerts (DECISIONS D-038); off by default.
  bool get budgetAlertsEnabled;

  Future<void> saveBudgetAlerts({required bool enabled});

  /// Keys of budget alerts already shown (see `budgetAlertKey`).
  Set<String> get sentBudgetAlerts;

  Future<void> saveSentBudgetAlerts(Set<String> keys);
}

class HiveReminderSettingsStore implements ReminderSettingsStore {
  HiveReminderSettingsStore(this._box);

  static const _enabledKey = 'billRemindersEnabled';
  static const _daysKey = 'billReminderDaysBefore';
  static const _hourKey = 'billReminderHour';
  static const _dailyEnabledKey = 'dailyReminderEnabled';
  static const _dailyHourKey = 'dailyReminderHour';
  static const _budgetAlertsKey = 'budgetAlertsEnabled';
  static const _sentBudgetAlertsKey = 'budgetAlertsSent';

  final Box<String> _box;
  final _changes = StreamController<BillReminderSettings>.broadcast();

  @override
  BillReminderSettings get billReminders {
    const defaults = BillReminderSettings();
    final days = int.tryParse(_box.get(_daysKey) ?? '');
    final hour = int.tryParse(_box.get(_hourKey) ?? '');
    return BillReminderSettings(
      enabled: _box.get(_enabledKey) == 'true',
      daysBefore: BillReminderSettings.daysBeforeOptions.contains(days)
          ? days!
          : defaults.daysBefore,
      hour: hour != null && hour >= 0 && hour < 24 ? hour : defaults.hour,
    );
  }

  @override
  Future<void> saveBillReminders(BillReminderSettings settings) async {
    await _box.putAll({
      _enabledKey: settings.enabled.toString(),
      _daysKey: settings.daysBefore.toString(),
      _hourKey: settings.hour.toString(),
    });
    _changes.add(billReminders);
  }

  @override
  DailyReminderSettings get dailyReminder {
    final hour = int.tryParse(_box.get(_dailyHourKey) ?? '');
    return DailyReminderSettings(
      enabled: _box.get(_dailyEnabledKey) == 'true',
      hour: hour != null && hour >= 0 && hour < 24
          ? hour
          : const DailyReminderSettings().hour,
    );
  }

  @override
  Future<void> saveDailyReminder(DailyReminderSettings settings) async {
    await _box.putAll({
      _dailyEnabledKey: settings.enabled.toString(),
      _dailyHourKey: settings.hour.toString(),
    });
    _changes.add(billReminders);
  }

  @override
  Stream<BillReminderSettings> watch() => _changes.stream;

  @override
  bool get budgetAlertsEnabled => _box.get(_budgetAlertsKey) == 'true';

  @override
  Future<void> saveBudgetAlerts({required bool enabled}) =>
      _box.put(_budgetAlertsKey, enabled.toString());

  @override
  Set<String> get sentBudgetAlerts {
    try {
      final decoded = jsonDecode(_box.get(_sentBudgetAlertsKey) ?? '[]');
      return {
        if (decoded is List)
          for (final key in decoded)
            if (key is String) key,
      };
    } on FormatException {
      return {};
    }
  }

  @override
  Future<void> saveSentBudgetAlerts(Set<String> keys) =>
      _box.put(_sentBudgetAlertsKey, jsonEncode(keys.toList()..sort()));
}

class InMemoryReminderSettingsStore implements ReminderSettingsStore {
  InMemoryReminderSettingsStore([
    this._settings = const BillReminderSettings(),
  ]);

  BillReminderSettings _settings;
  final _changes = StreamController<BillReminderSettings>.broadcast();

  @override
  BillReminderSettings get billReminders => _settings;

  @override
  Future<void> saveBillReminders(BillReminderSettings settings) async {
    _settings = settings;
    _changes.add(settings);
  }

  @override
  DailyReminderSettings dailyReminder = const DailyReminderSettings();

  @override
  Future<void> saveDailyReminder(DailyReminderSettings settings) async {
    dailyReminder = settings;
    _changes.add(_settings);
  }

  @override
  Stream<BillReminderSettings> watch() => _changes.stream;

  @override
  bool budgetAlertsEnabled = false;

  @override
  Future<void> saveBudgetAlerts({required bool enabled}) async =>
      budgetAlertsEnabled = enabled;

  @override
  Set<String> sentBudgetAlerts = {};

  @override
  Future<void> saveSentBudgetAlerts(Set<String> keys) async =>
      sentBudgetAlerts = {...keys};
}
