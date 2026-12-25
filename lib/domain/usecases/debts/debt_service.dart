import '../../entities/account.dart';
import '../../entities/debt.dart';
import '../../repositories/record_store.dart';
import '../../value_objects/money.dart';
import '../plan/plan_validation.dart';
import '../recurring/recurrence_schedule.dart';
import 'circle_schedule.dart';

/// Debt write operations. Entries never create income or expense; when an
/// account is chosen, only that account's balance moves
/// (PHASE_02_PRODUCT_STRATEGY accounting rules).
class DebtService {
  DebtService({
    required RecordStore<Debt> debts,
    required RecordStore<Account> accounts,
    required String Function() generateId,
    DateTime Function()? now,
  }) : _debts = debts,
       _accounts = accounts,
       _generateId = generateId,
       _now = now ?? DateTime.now;

  final RecordStore<Debt> _debts;
  final RecordStore<Account> _accounts;
  final String Function() _generateId;
  final DateTime Function() _now;

  Future<Debt> createDebt({
    required String personName,
    required DebtDirection direction,
    required Money amount,
    required DateTime date,
    String? accountId,
    DateTime? dueDate,
    String? note,
  }) async {
    final name = requireName(personName);
    requireAmount(amount);
    requireUsableAccount(accountId, await _accounts.getAll());
    final now = _now();
    final debt = Debt(
      id: _generateId(),
      personName: name,
      direction: direction,
      dueDate: dueDate,
      note: blankToNull(note),
      entries: [
        DebtEntry(
          id: _generateId(),
          kind: DebtEntryKind.principal,
          amount: amount,
          date: date,
          accountId: accountId,
        ),
      ],
      createdAt: now,
      updatedAt: now,
    );
    await _debts.save(debt);
    return debt;
  }

  /// Edits the person, due date and note; history is unchanged.
  Future<void> updateDetails({
    required String debtId,
    required String personName,
    DateTime? dueDate,
    String? note,
  }) async {
    final debt = await _find(debtId);
    await _debts.save(
      debt.copyWith(
        personName: requireName(personName),
        dueDate: dueDate,
        clearDueDate: dueDate == null,
        note: blankToNull(note),
        clearNote: blankToNull(note) == null,
        updatedAt: _now(),
      ),
    );
  }

  /// Starts following a money circle, possibly one that is already running:
  /// the first [turnsPaid] turns, and the pot if its turn is among them, are
  /// recorded without an account, since the balances have them already.
  /// Turns that were paid early are dated today, never in the future.
  Future<Debt> createCircle({
    required String name,
    required MoneyCircle circle,
    int turnsPaid = 0,
    String? note,
  }) async {
    final validName = requireName(name);
    requireAmount(circle.installment);
    if (!circle.isWellFormed || turnsPaid < 0 || turnsPaid > circle.turnCount) {
      throw const PlanValidationException(PlanFailureReason.invalidSchedule);
    }
    requireAmount(circle.payout);
    final now = _now();
    final today = RecurrenceSchedule.dateOnly(now);
    DateTime paidOn(int turn) {
      final due = circleTurnDate(circle, turn);
      return due.isAfter(today) ? today : due;
    }

    final debt = Debt(
      id: _generateId(),
      personName: validName,
      direction: DebtDirection.owedToMe,
      circle: circle,
      note: blankToNull(note),
      entries: [
        for (var turn = 1; turn <= turnsPaid; turn++) ...[
          DebtEntry(
            id: _generateId(),
            kind: DebtEntryKind.principal,
            amount: circle.installment,
            date: paidOn(turn),
          ),
          if (turn == circle.myTurn)
            DebtEntry(
              id: _generateId(),
              kind: DebtEntryKind.repayment,
              amount: circle.payout,
              date: paidOn(turn),
            ),
        ],
      ],
      createdAt: now,
      updatedAt: now,
    );
    await _debts.save(debt);
    return debt;
  }

  /// Renames a circle or moves the user's turn; people swap turns.
  Future<void> updateCircle({
    required String debtId,
    required String name,
    required int myTurn,
    String? note,
  }) async {
    final debt = await _find(debtId);
    final circle = debt.circle?.copyWith(myTurn: myTurn);
    if (circle == null || !circle.isWellFormed) {
      throw const PlanValidationException(PlanFailureReason.invalidSchedule);
    }
    await _debts.save(
      debt.copyWith(
        personName: requireName(name),
        circle: circle,
        note: blankToNull(note),
        clearNote: blankToNull(note) == null,
        updatedAt: _now(),
      ),
    );
  }

  /// Pays the next turn of a circle, or collects its pot. Both happen a
  /// fixed number of times, so a second tap cannot record one too many.
  Future<void> addCircleEntry({
    required String debtId,
    required DebtEntryKind kind,
    required DateTime date,
    String? accountId,
  }) async {
    requireUsableAccount(accountId, await _accounts.getAll());
    final debt = await _find(debtId);
    final circle = debt.circle;
    final isPayment = kind == DebtEntryKind.principal;
    if (circle == null ||
        (isPayment
            ? debt.turnsPaid >= circle.turnCount
            : debt.isPayoutReceived)) {
      throw const PlanValidationException(PlanFailureReason.amountTooHigh);
    }
    await _debts.save(
      debt.copyWith(
        entries: [
          ...debt.entries,
          DebtEntry(
            id: _generateId(),
            kind: kind,
            amount: isPayment ? circle.installment : circle.payout,
            date: date,
            accountId: accountId,
          ),
        ],
        updatedAt: _now(),
      ),
    );
  }

  /// Adds more principal or records a repayment. A repayment may not be
  /// larger than what is still owed.
  Future<void> addEntry({
    required String debtId,
    required DebtEntryKind kind,
    required Money amount,
    required DateTime date,
    String? accountId,
    String? note,
  }) async {
    requireAmount(amount);
    requireUsableAccount(accountId, await _accounts.getAll());
    final debt = await _find(debtId);
    if (debt.circle != null) {
      // Any amount would break the count of turns; see [addCircleEntry].
      throw const PlanValidationException(PlanFailureReason.invalidSchedule);
    }
    if (kind == DebtEntryKind.repayment && amount > debt.remaining) {
      throw const PlanValidationException(PlanFailureReason.amountTooHigh);
    }
    await _debts.save(
      debt.copyWith(
        entries: [
          ...debt.entries,
          DebtEntry(
            id: _generateId(),
            kind: kind,
            amount: amount,
            date: date,
            accountId: accountId,
            note: blankToNull(note),
          ),
        ],
        updatedAt: _now(),
      ),
    );
  }

  /// Removes one entry; removing the last one deletes the debt. A
  /// principal entry cannot be removed while the repayments recorded would
  /// then exceed what was owed: that would leave a debt repaid more than
  /// its amount, with account balances still moved by those repayments.
  /// Neither applies to a circle: it exists before its first payment, and
  /// collecting more than was paid so far is its whole point.
  Future<void> deleteEntry({
    required String debtId,
    required String entryId,
  }) async {
    final debt = await _find(debtId);
    final entries = debt.entries.where((e) => e.id != entryId).toList();
    if (debt.circle != null) {
      await _debts.save(debt.copyWith(entries: entries, updatedAt: _now()));
      return;
    }
    if (entries.isEmpty) {
      await _debts.delete(debtId);
      return;
    }
    final after = debt.copyWith(entries: entries);
    if (after.repaid > after.principal) {
      throw const PlanValidationException(
        PlanFailureReason.entryHasRepayments,
      );
    }
    await _debts.save(debt.copyWith(entries: entries, updatedAt: _now()));
  }

  Future<void> deleteDebt(String debtId) => _debts.delete(debtId);

  Future<void> restoreDebt(Debt debt) => _debts.save(debt);

  Future<Debt> _find(String id) async {
    for (final debt in await _debts.getAll()) {
      if (debt.id == id) {
        return debt;
      }
    }
    throw const PlanValidationException(PlanFailureReason.notFound);
  }
}
