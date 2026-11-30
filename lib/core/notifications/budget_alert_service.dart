import 'dart:async';

import '../../domain/entities/budget.dart';
import '../../domain/entities/budget_progress.dart';
import '../../domain/entities/financial_transaction.dart';
import '../../domain/usecases/budgets/calculate_budget_progress.dart';
import '../diagnostics/app_logger.dart';
import 'budget_alert_planner.dart';
import 'notification_gateway.dart';
import 'reminder_settings_store.dart';

/// Localized text for one alert. [categoryName] is `null` when names must
/// stay off the lock screen (app lock or hidden amounts) or the category is
/// gone. Amounts are never included.
typedef BudgetAlertText =
    ({String title, String body}) Function(
      PlannedBudgetAlert alert, {
      required String? categoryName,
    });

/// Shows "nearly used" / "exceeded" alerts when spending crosses a
/// budget's thresholds (DECISIONS D-038). Alerts are immediate (spending
/// is entered in the app), never scheduled. Off by default; enabling it
/// records the current state first, so existing overspending does not
/// produce a burst of alerts.
class BudgetAlertService {
  BudgetAlertService({
    required NotificationGateway gateway,
    required ReminderSettingsStore settings,
    required Future<List<Budget>> Function() budgets,
    required Future<List<FinancialTransaction>> Function() transactions,
    required int Function() firstWeekday,
    required Future<bool> Function() hideNames,
    required Future<String?> Function(String categoryId) categoryName,
    required BudgetAlertText text,
    CalculateBudgetProgress calculate = const CalculateBudgetProgress(),
    DateTime Function()? now,
  }) : _gateway = gateway,
       _settings = settings,
       _budgets = budgets,
       _transactions = transactions,
       _firstWeekday = firstWeekday,
       _hideNames = hideNames,
       _categoryName = categoryName,
       _text = text,
       _calculate = calculate,
       _now = now ?? DateTime.now;

  static const payload = 'budgets';

  final NotificationGateway _gateway;
  final ReminderSettingsStore _settings;
  final Future<List<Budget>> Function() _budgets;
  final Future<List<FinancialTransaction>> Function() _transactions;
  final int Function() _firstWeekday;
  final Future<bool> Function() _hideNames;
  final Future<String?> Function(String categoryId) _categoryName;
  final BudgetAlertText _text;
  final CalculateBudgetProgress _calculate;
  final DateTime Function() _now;

  Future<void> _queue = Future.value();

  /// Checks budgets and shows any new alert. Calls run one at a time, so
  /// two quick saves never alert twice.
  Future<void> check() => _serial(_checkOnce);

  /// Marks the current state as seen (call when the user turns alerts on).
  Future<void> baseline() => _serial(() async {
    final now = _now();
    final alerts = planBudgetAlerts(
      progress: await _progress(now),
      sent: _settings.sentBudgetAlerts,
      now: now,
    );
    await _remember(coveredBudgetAlertKeys(alerts), now);
  });

  Future<void> _serial(Future<void> Function() task) {
    final next = _queue.then((_) => task());
    _queue = next.catchError((Object _) {});
    return next;
  }

  Future<void> _checkOnce() async {
    if (!_settings.budgetAlertsEnabled) {
      return;
    }
    try {
      final now = _now();
      final alerts = planBudgetAlerts(
        progress: await _progress(now),
        sent: _settings.sentBudgetAlerts,
        now: now,
      );
      if (alerts.isEmpty) {
        return;
      }
      // Remember first: a failed post is better than a repeated one.
      await _remember(coveredBudgetAlertKeys(alerts), now);
      final showName = !await _hideNames();
      for (final alert in alerts) {
        final text = _text(
          alert,
          categoryName: showName
              ? await _categoryName(alert.progress.budget.categoryId)
              : null,
        );
        await _gateway.show(
          InstantNotification(
            id: alert.notificationId,
            title: text.title,
            body: text.body,
            payload: payload,
          ),
        );
      }
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('budget-alerts', error, stackTrace: stackTrace);
    }
  }

  Future<List<BudgetProgress>> _progress(DateTime now) async {
    return _calculate(
      budgets: await _budgets(),
      transactions: await _transactions(),
      reference: now,
      firstWeekday: _firstWeekday(),
    );
  }

  Future<void> _remember(Set<String> keys, DateTime now) {
    return _settings.saveSentBudgetAlerts(
      pruneBudgetAlertKeys({..._settings.sentBudgetAlerts, ...keys}, now),
    );
  }
}

/// Debounced [BudgetAlertService.check] on every transaction or budget
/// change, plus once at start.
class BudgetAlertCoordinator {
  BudgetAlertCoordinator({
    required BudgetAlertService service,
    required List<Stream<Object?>> changes,
    Duration debounce = const Duration(milliseconds: 800),
  }) : _service = service,
       _changes = changes,
       _debounce = debounce;

  final BudgetAlertService _service;
  final List<Stream<Object?>> _changes;
  final Duration _debounce;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  Timer? _timer;

  Future<void> start() async {
    if (_subscriptions.isNotEmpty) {
      return;
    }
    for (final stream in _changes) {
      _subscriptions.add(
        stream.listen((_) => _schedule(), onError: (Object _) {}),
      );
    }
    await _service.check();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(_debounce, () => unawaited(_service.check()));
  }

  Future<void> dispose() async {
    _timer?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
  }
}
