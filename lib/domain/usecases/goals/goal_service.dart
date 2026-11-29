import '../../entities/account.dart';
import '../../entities/savings_goal.dart';
import '../../repositories/record_store.dart';
import '../../value_objects/money.dart';
import '../plan/plan_validation.dart';

/// Savings goal operations. Goals are virtual: nothing here touches
/// account balances (DECISIONS D-029).
class GoalService {
  GoalService({
    required RecordStore<SavingsGoal> goals,
    required RecordStore<Account> accounts,
    required String Function() generateId,
    DateTime Function()? now,
  }) : _goals = goals,
       _accounts = accounts,
       _generateId = generateId,
       _now = now ?? DateTime.now;

  final RecordStore<SavingsGoal> _goals;
  final RecordStore<Account> _accounts;
  final String Function() _generateId;
  final DateTime Function() _now;

  Future<SavingsGoal> saveGoal({
    required String name,
    required Money target,
    required String iconKey,
    required int colorValue,
    String? id,
    DateTime? deadline,
    String? linkedAccountId,
  }) async {
    final trimmed = requireName(name);
    requireAmount(target);
    if (linkedAccountId != null &&
        !(await _accounts.getAll()).any((a) => a.id == linkedAccountId)) {
      throw const PlanValidationException(PlanFailureReason.unknownAccount);
    }
    final now = _now();
    final existing = id == null ? null : await _findOrNull(id);
    final goal = existing == null
        ? SavingsGoal(
            id: id ?? _generateId(),
            name: trimmed,
            target: target,
            iconKey: iconKey,
            colorValue: colorValue,
            deadline: deadline,
            linkedAccountId: linkedAccountId,
            entries: const [],
            createdAt: now,
            updatedAt: now,
          )
        : existing.copyWith(
            name: trimmed,
            target: target,
            iconKey: iconKey,
            colorValue: colorValue,
            deadline: deadline,
            clearDeadline: deadline == null,
            linkedAccountId: linkedAccountId,
            clearLinkedAccount: linkedAccountId == null,
            updatedAt: now,
          );
    await _goals.save(goal);
    return goal;
  }

  /// Adds a contribution (positive [amount]) or a withdrawal (negative).
  /// A withdrawal cannot exceed what is saved.
  Future<void> addEntry({
    required String goalId,
    required Money amount,
    required DateTime date,
    String? note,
  }) async {
    requireAmount(amount.abs());
    final goal = await _findOrNull(goalId);
    if (goal == null) {
      throw const PlanValidationException(PlanFailureReason.notFound);
    }
    if (amount.isNegative && amount.abs() > goal.saved) {
      throw const PlanValidationException(PlanFailureReason.amountTooHigh);
    }
    await _goals.save(
      goal.copyWith(
        entries: [
          ...goal.entries,
          GoalEntry(
            id: _generateId(),
            amount: amount,
            date: date,
            note: blankToNull(note),
          ),
        ],
        updatedAt: _now(),
      ),
    );
  }

  Future<void> setArchived(String goalId, {required bool archived}) async {
    final goal = await _findOrNull(goalId);
    if (goal != null) {
      await _goals.save(goal.copyWith(isArchived: archived, updatedAt: _now()));
    }
  }

  Future<void> deleteGoal(String goalId) => _goals.delete(goalId);

  Future<void> restoreGoal(SavingsGoal goal) => _goals.save(goal);

  Future<SavingsGoal?> _findOrNull(String id) async {
    for (final goal in await _goals.getAll()) {
      if (goal.id == id) {
        return goal;
      }
    }
    return null;
  }
}
