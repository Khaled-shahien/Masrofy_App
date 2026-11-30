import 'package:equatable/equatable.dart';

import '../../domain/entities/budget_progress.dart';
import '../../domain/usecases/budgets/budget_rules.dart';

/// How far a budget's current window is used.
enum BudgetAlertLevel { nearlyUsed, exceeded }

/// One alert to show now.
class PlannedBudgetAlert extends Equatable {
  const PlannedBudgetAlert({
    required this.key,
    required this.level,
    required this.progress,
  });

  /// `budgetId|yyyy-mm-dd of the window start|level`: one alert per level
  /// per window, so a new week or month can alert again.
  final String key;
  final BudgetAlertLevel level;
  final BudgetProgress progress;

  /// Deterministic notification ID (FNV-1a, 31-bit).
  int get notificationId => budgetAlertNotificationId(key);

  @override
  List<Object?> get props => [key, level, progress];
}

/// Share of the limit that counts as "nearly used": the budget card's
/// "approaching" status.
const budgetAlertNearlyUsedRatio = BudgetRules.approachingLimitRatio;

/// Keys older than this many days (by window start) are forgotten.
const budgetAlertMemoryDays = 120;

String budgetAlertKey(BudgetProgress progress, BudgetAlertLevel level) {
  final start = progress.window.start;
  final day =
      '${start.year}-${start.month.toString().padLeft(2, '0')}-'
      '${start.day.toString().padLeft(2, '0')}';
  return '${progress.budget.id}|$day|${level.name}';
}

/// Decides which alerts to show. Pure: [sent] holds keys already shown.
///
/// A budget that jumps straight past its limit gets one "exceeded" alert,
/// not two. Archived budgets and windows that have not started never
/// alert.
List<PlannedBudgetAlert> planBudgetAlerts({
  required Iterable<BudgetProgress> progress,
  required Set<String> sent,
  required DateTime now,
}) {
  final alerts = <PlannedBudgetAlert>[];
  for (final item in progress) {
    if (item.budget.isArchived || !item.window.contains(now)) {
      continue;
    }
    final ratio = item.progressRatio;
    final level = ratio >= 1
        ? BudgetAlertLevel.exceeded
        : ratio >= budgetAlertNearlyUsedRatio
        ? BudgetAlertLevel.nearlyUsed
        : null;
    if (level == null) {
      continue;
    }
    final key = budgetAlertKey(item, level);
    if (sent.contains(key)) {
      continue;
    }
    alerts.add(PlannedBudgetAlert(key: key, level: level, progress: item));
  }
  return alerts;
}

/// Every key [alerts] covers: an "exceeded" alert also covers the
/// "nearly used" level of the same window.
Set<String> coveredBudgetAlertKeys(Iterable<PlannedBudgetAlert> alerts) => {
  for (final alert in alerts) ...[
    alert.key,
    if (alert.level == BudgetAlertLevel.exceeded)
      budgetAlertKey(alert.progress, BudgetAlertLevel.nearlyUsed),
  ],
};

/// Drops keys whose window started more than [budgetAlertMemoryDays] ago.
Set<String> pruneBudgetAlertKeys(Set<String> keys, DateTime now) {
  final cutoff = DateTime(now.year, now.month, now.day - budgetAlertMemoryDays);
  return {
    for (final key in keys)
      if (_windowStart(key) case final start? when !start.isBefore(cutoff)) key,
  };
}

DateTime? _windowStart(String key) {
  final parts = key.split('|');
  if (parts.length != 3) {
    return null;
  }
  final date = DateTime.tryParse(parts[1]);
  return date == null ? null : DateTime(date.year, date.month, date.day);
}

/// Deterministic 31-bit ID. Alerts are shown at once, never scheduled, so
/// they are not in the pending set that bill reminders reconcile.
int budgetAlertNotificationId(String key) {
  var hash = 0x811c9dc5;
  for (final unit in 'budget:$key'.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return hash & 0x7FFFFFFF;
}
