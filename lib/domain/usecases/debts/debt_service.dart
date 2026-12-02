import '../../entities/account.dart';
import '../../entities/debt.dart';
import '../../repositories/record_store.dart';
import '../../value_objects/money.dart';
import '../plan/plan_validation.dart';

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
  Future<void> deleteEntry({
    required String debtId,
    required String entryId,
  }) async {
    final debt = await _find(debtId);
    final entries = debt.entries.where((e) => e.id != entryId).toList();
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
