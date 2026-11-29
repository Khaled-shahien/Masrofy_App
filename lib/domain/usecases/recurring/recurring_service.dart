import 'package:equatable/equatable.dart';

import '../../entities/account.dart';
import '../../entities/category.dart';
import '../../entities/financial_transaction.dart';
import '../../entities/recurring_payment.dart';
import '../../entities/transaction_type.dart';
import '../../repositories/category_repository.dart';
import '../../repositories/record_store.dart';
import '../../value_objects/money.dart';
import '../plan/plan_validation.dart';
import '../transactions/save_transaction.dart';
import 'recurrence_schedule.dart';

/// Where a recurring payment stands today.
enum BillStatus { overdue, dueToday, dueSoon, upcoming, paused, finished }

/// A recurring payment with its next open due date.
class BillView extends Equatable {
  const BillView({
    required this.rule,
    required this.nextDue,
    required this.daysUntilDue,
    required this.paidCount,
    required this.status,
  });

  final RecurringPayment rule;

  /// `null` when the schedule has ended.
  final DateTime? nextDue;

  /// Negative when overdue; `null` without a next due date.
  final int? daysUntilDue;
  final int paidCount;
  final BillStatus status;

  bool get isActive =>
      status != BillStatus.paused && status != BillStatus.finished;

  @override
  List<Object?> get props => [rule, nextDue, daysUntilDue, paidCount, status];
}

/// Days before the due date when a bill counts as "due soon".
const billDueSoonDays = 7;

/// Builds the bill list, most urgent first. A date is paid when a
/// transaction with its deterministic ID exists (DECISIONS D-030).
List<BillView> buildBillViews({
  required Iterable<RecurringPayment> rules,
  required Iterable<FinancialTransaction> transactions,
  required DateTime now,
}) {
  final transactionIds = {for (final t in transactions) t.id};
  final paidCounts = <String, int>{};
  for (final transaction in transactions) {
    final ruleId = transaction.recurringId;
    if (ruleId != null) {
      paidCounts[ruleId] = (paidCounts[ruleId] ?? 0) + 1;
    }
  }
  final today = RecurrenceSchedule.dateOnly(now);
  final views = [
    for (final rule in rules)
      _viewFor(rule, transactionIds, paidCounts[rule.id] ?? 0, today),
  ];
  views.sort((a, b) {
    final order = a.status.index.compareTo(b.status.index);
    if (order != 0) {
      return order;
    }
    final aDue = a.nextDue;
    final bDue = b.nextDue;
    if (aDue == null || bDue == null) {
      return a.rule.title.compareTo(b.rule.title);
    }
    return aDue.compareTo(bDue);
  });
  return views;
}

BillView _viewFor(
  RecurringPayment rule,
  Set<String> transactionIds,
  int paidCount,
  DateTime today,
) {
  final next = RecurrenceSchedule.nextOpenOccurrence(
    rule,
    isPaid: (date) => transactionIds.contains(
      RecurrenceSchedule.transactionIdFor(rule.id, date),
    ),
  );
  // Whole calendar days; DateTime difference is DST-safe on UTC dates.
  final days = next == null
      ? null
      : DateTime.utc(
          next.year,
          next.month,
          next.day,
        ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  final status = switch ((rule.isPaused, days)) {
    (_, null) => BillStatus.finished,
    (true, _) => BillStatus.paused,
    (false, final int d) when d < 0 => BillStatus.overdue,
    (false, 0) => BillStatus.dueToday,
    (false, final int d) when d <= billDueSoonDays => BillStatus.dueSoon,
    _ => BillStatus.upcoming,
  };
  return BillView(
    rule: rule,
    nextDue: next,
    daysUntilDue: days,
    paidCount: paidCount,
    status: status,
  );
}

/// Recurring payment operations.
class RecurringService {
  RecurringService({
    required RecordStore<RecurringPayment> rules,
    required RecordStore<Account> accounts,
    required CategoryRepository categories,
    required SaveTransaction saveTransaction,
    required String Function() generateId,
    DateTime Function()? now,
  }) : _rules = rules,
       _accounts = accounts,
       _categories = categories,
       _saveTransaction = saveTransaction,
       _generateId = generateId,
       _now = now ?? DateTime.now;

  /// Upper bound for installment counts.
  static const maxOccurrenceLimit = 600;

  final RecordStore<RecurringPayment> _rules;
  final RecordStore<Account> _accounts;
  final CategoryRepository _categories;
  final SaveTransaction _saveTransaction;
  final String Function() _generateId;
  final DateTime Function() _now;

  Future<RecurringPayment> saveRule({
    required String title,
    required TransactionType type,
    required Money amount,
    required String categoryId,
    required RecurrenceFrequency frequency,
    required DateTime startDate,
    String? id,
    int interval = 1,
    bool isVariableAmount = false,
    String? accountId,
    int? occurrenceLimit,
    String? note,
  }) async {
    final name = requireName(title);
    requireAmount(amount);
    if (interval < 1 ||
        interval > 12 ||
        (occurrenceLimit != null &&
            (occurrenceLimit < 1 || occurrenceLimit > maxOccurrenceLimit))) {
      throw const PlanValidationException(PlanFailureReason.invalidSchedule);
    }
    requireUsableAccount(accountId, await _accounts.getAll());
    final category = await _category(categoryId);
    if (category == null || category.type != type) {
      throw const PlanValidationException(PlanFailureReason.unknownCategory);
    }
    final now = _now();
    final existing = id == null ? null : await _findOrNull(id);
    final start = RecurrenceSchedule.dateOnly(startDate);
    final rule = existing == null
        ? RecurringPayment(
            id: id ?? _generateId(),
            title: name,
            type: type,
            amount: amount,
            isVariableAmount: isVariableAmount,
            categoryId: categoryId,
            accountId: accountId,
            frequency: frequency,
            interval: interval,
            startDate: start,
            occurrenceLimit: occurrenceLimit,
            note: blankToNull(note),
            createdAt: now,
            updatedAt: now,
          )
        : existing.copyWith(
            title: name,
            type: type,
            amount: amount,
            isVariableAmount: isVariableAmount,
            categoryId: categoryId,
            accountId: accountId,
            clearAccountId: accountId == null,
            frequency: frequency,
            interval: interval,
            startDate: start,
            occurrenceLimit: occurrenceLimit,
            clearOccurrenceLimit: occurrenceLimit == null,
            note: blankToNull(note),
            clearNote: blankToNull(note) == null,
            updatedAt: now,
          );
    await _rules.save(rule);
    return rule;
  }

  /// Records the occurrence due on [dueDate] as a real transaction. Calling
  /// it twice for the same date overwrites the same record instead of
  /// creating a duplicate.
  Future<void> markPaid({
    required String ruleId,
    required DateTime dueDate,
    required Money amount,
    required DateTime paidOn,
    String? accountId,
  }) async {
    final rule = await _find(ruleId);
    await _saveTransaction(
      SaveTransactionInput(
        id: RecurrenceSchedule.transactionIdFor(rule.id, dueDate),
        type: rule.type,
        amount: amount,
        categoryId: rule.categoryId,
        date: paidOn,
        note: rule.title,
        accountId: accountId,
        recurringId: rule.id,
      ),
    );
  }

  /// Skips one occurrence without recording anything.
  Future<void> skip({required String ruleId, required DateTime dueDate}) async {
    final rule = await _find(ruleId);
    final date = RecurrenceSchedule.dateOnly(dueDate);
    if (rule.skippedDates.contains(date)) {
      return;
    }
    await _rules.save(
      rule.copyWith(
        skippedDates: [...rule.skippedDates, date],
        updatedAt: _now(),
      ),
    );
  }

  Future<void> setPaused(String ruleId, {required bool paused}) async {
    final rule = await _find(ruleId);
    await _rules.save(rule.copyWith(isPaused: paused, updatedAt: _now()));
  }

  /// Deletes the rule; payments already recorded stay as transactions.
  Future<void> deleteRule(String ruleId) => _rules.delete(ruleId);

  Future<void> restoreRule(RecurringPayment rule) => _rules.save(rule);

  Future<Category?> _category(String id) async {
    for (final category in await _categories.getCategories(
      includeHidden: true,
    )) {
      if (category.id == id) {
        return category;
      }
    }
    return null;
  }

  Future<RecurringPayment> _find(String id) async {
    final rule = await _findOrNull(id);
    if (rule == null) {
      throw const PlanValidationException(PlanFailureReason.notFound);
    }
    return rule;
  }

  Future<RecurringPayment?> _findOrNull(String id) async {
    for (final rule in await _rules.getAll()) {
      if (rule.id == id) {
        return rule;
      }
    }
    return null;
  }
}
