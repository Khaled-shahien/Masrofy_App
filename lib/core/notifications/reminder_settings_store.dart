import 'dart:async';

import 'package:hive_ce/hive.dart';

import 'bill_reminder_planner.dart';

/// Device-local reminder preferences. Not part of backups: notification
/// permission and delivery belong to the device, not to the data.
abstract interface class ReminderSettingsStore {
  BillReminderSettings get billReminders;

  Future<void> saveBillReminders(BillReminderSettings settings);

  /// Emits after every save.
  Stream<BillReminderSettings> watch();
}

class HiveReminderSettingsStore implements ReminderSettingsStore {
  HiveReminderSettingsStore(this._box);

  static const _enabledKey = 'billRemindersEnabled';
  static const _daysKey = 'billReminderDaysBefore';
  static const _hourKey = 'billReminderHour';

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
  Stream<BillReminderSettings> watch() => _changes.stream;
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
  Stream<BillReminderSettings> watch() => _changes.stream;
}
