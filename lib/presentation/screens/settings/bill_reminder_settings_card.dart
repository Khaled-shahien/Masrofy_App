import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/notifications/bill_reminder_planner.dart';
import '../../../core/notifications/budget_alert_service.dart';
import '../../../core/notifications/daily_reminder_planner.dart';
import '../../../core/notifications/notification_gateway.dart';
import '../../../core/notifications/reminder_settings_store.dart';
import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../widgets/feedback/app_snack.dart';
import 'settings_icon.dart';

/// Turns bill reminders on/off and picks when they fire. Permission is
/// requested only at the moment the user enables reminders.
class BillReminderSettingsCard extends StatefulWidget {
  const BillReminderSettingsCard({
    required this.store,
    required this.permissions,
    this.budgetAlerts,
    super.key,
  });

  final ReminderSettingsStore store;
  final NotificationPermissions permissions;

  /// Shows the budget alerts switch when provided.
  final BudgetAlertService? budgetAlerts;

  @override
  State<BillReminderSettingsCard> createState() =>
      _BillReminderSettingsCardState();
}

class _BillReminderSettingsCardState extends State<BillReminderSettingsCard> {
  late BillReminderSettings _settings = widget.store.billReminders;
  late bool _budgetAlerts = widget.store.budgetAlertsEnabled;
  late DailyReminderSettings _daily = widget.store.dailyReminder;
  bool _busy = false;

  /// Asks permission the first time; returns whether it was granted.
  Future<bool> _ensurePermission() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    var granted = false;
    try {
      granted = await widget.permissions.request();
    } on Object {
      granted = false;
    }
    if (mounted) {
      setState(() => _busy = false);
      if (!granted) {
        showAppSnackOn(
          messenger,
          l10n,
          l10n.billRemindersPermissionDenied,
          cue: FeedbackCue.error,
        );
      }
    }
    return granted && mounted;
  }

  Future<void> _toggleBudgetAlerts(bool enabled) async {
    if (enabled && !await _ensurePermission()) {
      return;
    }
    if (enabled) {
      // Today's state counts as already seen: no burst of old alerts.
      await widget.budgetAlerts!.baseline();
    }
    await widget.store.saveBudgetAlerts(enabled: enabled);
    if (mounted) {
      setState(() => _budgetAlerts = enabled);
    }
  }

  Future<void> _saveDaily(DailyReminderSettings settings) async {
    setState(() => _daily = settings);
    await widget.store.saveDailyReminder(settings);
  }

  Future<void> _toggleDaily(bool enabled) async {
    if (enabled && !await _ensurePermission()) {
      return;
    }
    await _saveDaily(_daily.copyWith(enabled: enabled));
  }

  Future<void> _save(BillReminderSettings settings) async {
    setState(() => _settings = settings);
    await widget.store.saveBillReminders(settings);
  }

  Future<void> _toggle(bool enabled) async {
    if (!enabled) {
      await _save(_settings.copyWith(enabled: false));
      return;
    }
    if (!await _ensurePermission()) {
      return;
    }
    await _save(_settings.copyWith(enabled: true));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Own Material so the switch tile's ink shows inside the decorated
    // settings section.
    return Material(
      key: const ValueKey('settings-bill-reminders-card'),
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            key: const ValueKey('daily-reminder-switch'),
            secondary: const SettingsIcon(Icons.edit_notifications_outlined),
            title: Text(l10n.dailyReminderToggle),
            subtitle: Text(l10n.dailyReminderSubtitle),
            value: _daily.enabled,
            onChanged: _busy ? null : (v) => unawaited(_toggleDaily(v)),
          ),
          if (_daily.enabled)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: _HourField(
                key: const ValueKey('daily-reminder-hour-field'),
                hour: _daily.hour,
                options: DailyReminderSettings.hourOptions,
                onChanged: (hour) =>
                    unawaited(_saveDaily(_daily.copyWith(hour: hour))),
              ),
            ),
          SwitchListTile(
            key: const ValueKey('bill-reminders-switch'),
            secondary: const SettingsIcon(
              Icons.notifications_active_outlined,
            ),
            title: Text(l10n.billRemindersToggle),
            subtitle: Text(l10n.billRemindersSubtitle),
            value: _settings.enabled,
            onChanged: _busy ? null : (v) => unawaited(_toggle(v)),
          ),
          if (_settings.enabled)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<int>(
                    key: const ValueKey('bill-reminder-days-field'),
                    initialValue: _settings.daysBefore,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.billReminderDaysLabel,
                    ),
                    items: [
                      for (final days in BillReminderSettings.daysBeforeOptions)
                        DropdownMenuItem(
                          value: days,
                          child: Text(
                            l10n.digits(l10n.billReminderDaysOption(days)),
                          ),
                        ),
                    ],
                    onChanged: (days) => unawaited(
                      _save(_settings.copyWith(daysBefore: days)),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _HourField(
                    key: const ValueKey('bill-reminder-hour-field'),
                    hour: _settings.hour,
                    options: BillReminderSettings.hourOptions,
                    onChanged: (hour) =>
                        unawaited(_save(_settings.copyWith(hour: hour))),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.billRemindersPrivacyNote,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          if (widget.budgetAlerts != null)
            SwitchListTile(
              key: const ValueKey('budget-alerts-switch'),
              secondary: const SettingsIcon(Icons.savings_outlined),
              title: Text(l10n.budgetAlertsToggle),
              subtitle: Text(l10n.budgetAlertsSubtitle),
              value: _budgetAlerts,
              onChanged: _busy
                  ? null
                  : (v) => unawaited(_toggleBudgetAlerts(v)),
            ),
        ],
      ),
    );
  }
}

class _HourField extends StatelessWidget {
  const _HourField({
    required this.hour,
    required this.options,
    required this.onChanged,
    super.key,
  });

  final int hour;
  final List<int> options;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    return DropdownButtonFormField<int>(
      initialValue: options.contains(hour) ? hour : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: l10n.billReminderHourLabel,
      ),
      items: [
        for (final option in options)
          DropdownMenuItem(
            value: option,
            child: Text(
              l10n.digits(
                material.formatTimeOfDay(TimeOfDay(hour: option, minute: 0)),
              ),
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
