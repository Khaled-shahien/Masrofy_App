import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/notifications/bill_reminder_planner.dart';
import '../../../core/notifications/budget_alert_service.dart';
import '../../../core/notifications/notification_gateway.dart';
import '../../../core/notifications/reminder_settings_store.dart';
import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../widgets/feedback/app_snack.dart';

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
    final materialL10n = MaterialLocalizations.of(context);
    // Own Material so the switch tile's ink shows inside the decorated
    // settings section.
    return Material(
      key: const ValueKey('settings-bill-reminders-card'),
      type: MaterialType.transparency,
      child: Padding(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              key: const ValueKey('bill-reminders-switch'),
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.notifications_active_outlined),
              title: Text(l10n.billRemindersToggle),
              subtitle: Text(l10n.billRemindersSubtitle),
              value: _settings.enabled,
              onChanged: _busy ? null : (v) => unawaited(_toggle(v)),
            ),
            if (_settings.enabled)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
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
                        for (final days
                            in BillReminderSettings.daysBeforeOptions)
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
                    DropdownButtonFormField<int>(
                      key: const ValueKey('bill-reminder-hour-field'),
                      initialValue:
                          BillReminderSettings.hourOptions.contains(
                            _settings.hour,
                          )
                          ? _settings.hour
                          : null,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.billReminderHourLabel,
                      ),
                      items: [
                        for (final hour in BillReminderSettings.hourOptions)
                          DropdownMenuItem(
                            value: hour,
                            child: Text(
                              materialL10n.formatTimeOfDay(
                                TimeOfDay(hour: hour, minute: 0),
                              ),
                            ),
                          ),
                      ],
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
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.savings_outlined),
                title: Text(l10n.budgetAlertsToggle),
                subtitle: Text(l10n.budgetAlertsSubtitle),
                value: _budgetAlerts,
                onChanged: _busy
                    ? null
                    : (v) => unawaited(_toggleBudgetAlerts(v)),
              ),
          ],
        ),
      ),
    );
  }
}
