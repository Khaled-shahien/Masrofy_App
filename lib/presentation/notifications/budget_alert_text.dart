import 'package:flutter/widgets.dart';

import '../../core/notifications/budget_alert_planner.dart';
import '../../domain/entities/category.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/categories/category_localization.dart';

AppLocalizations _l10n(String localeCode) =>
    lookupAppLocalizations(Locale(localeCode == 'en' ? 'en' : 'ar'));

/// Localized alert text without a BuildContext. No amounts, ever; the
/// category is named only when [categoryName] is given.
({String title, String body}) budgetAlertText(
  String localeCode,
  PlannedBudgetAlert alert, {
  required String? categoryName,
}) {
  final l10n = _l10n(localeCode);
  final exceeded = alert.level == BudgetAlertLevel.exceeded;
  return (
    title: exceeded
        ? l10n.budgetAlertExceededTitle
        : l10n.budgetAlertNearlyTitle,
    body: switch ((exceeded, categoryName)) {
      (true, final String name) => l10n.budgetAlertExceededBody(name),
      (false, final String name) => l10n.budgetAlertNearlyBody(name),
      (true, null) => l10n.budgetAlertExceededBodyGeneric,
      (false, null) => l10n.budgetAlertNearlyBodyGeneric,
    },
  );
}

/// A category's display name in [localeCode], outside the widget tree.
String localizedCategoryNameFor(String localeCode, Category category) =>
    localizedCategoryName(_l10n(localeCode), category);
