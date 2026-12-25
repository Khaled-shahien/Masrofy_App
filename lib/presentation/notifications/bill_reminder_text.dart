import 'package:flutter/widgets.dart';

import '../../core/notifications/bill_reminder_planner.dart';
import '../../core/text/localized_digits.dart';
import '../../domain/entities/transaction_type.dart';
import '../../domain/usecases/debts/circle_schedule.dart';
import '../../l10n/generated/app_localizations.dart';

/// Builds localized reminder text in [localeCode] without a BuildContext
/// (scheduling runs outside the widget tree). No amounts, ever.
({String title, String body}) billReminderText(
  String localeCode,
  PlannedBillReminder reminder, {
  required bool showName,
}) {
  final l10n = lookupAppLocalizations(
    Locale(localeCode == 'en' ? 'en' : 'ar'),
  );
  final fire = reminder.fireAt;
  final due = reminder.dueDate;
  final days = DateTime.utc(
    due.year,
    due.month,
    due.day,
  ).difference(DateTime.utc(fire.year, fire.month, fire.day)).inDays;
  final when = l10n.digits(l10n.billReminderWhen(days));
  final rule = reminder.rule;
  if (isCircleRule(rule)) {
    return (
      title: l10n.circleReminderTitle,
      body: !showName
          ? l10n.circleReminderGeneric(when)
          : rule.type == TransactionType.income
          ? l10n.circleReminderPayout(rule.title, when)
          : l10n.billReminderBody(rule.title, when),
    );
  }
  return (
    title: l10n.billReminderTitle,
    body: showName
        ? l10n.billReminderBody(rule.title, when)
        : l10n.billReminderBodyGeneric(when),
  );
}

/// The daily reminder's text in [localeCode].
({String title, String body}) dailyReminderText(String localeCode) {
  final l10n = lookupAppLocalizations(
    Locale(localeCode == 'en' ? 'en' : 'ar'),
  );
  return (
    title: l10n.dailyReminderTitle,
    body: l10n.digits(l10n.dailyReminderBody),
  );
}
