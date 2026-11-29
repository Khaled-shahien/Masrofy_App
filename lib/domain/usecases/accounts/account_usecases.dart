import '../../entities/account.dart';
import '../../entities/account_movement.dart';
import '../../entities/debt.dart';
import '../../entities/financial_transaction.dart';
import '../../repositories/record_store.dart';
import '../../value_objects/money.dart';

/// Why an account operation was rejected.
enum AccountFailureReason {
  invalidName,
  invalidAmount,
  sameAccount,
  unknownAccount,
  archivedAccount,
  accountInUse,
}

class AccountValidationException implements Exception {
  const AccountValidationException(this.reason);

  final AccountFailureReason reason;

  @override
  String toString() => 'AccountValidationException($reason)';
}

/// Longest allowed account name.
const maxAccountNameLength = 40;

/// Account write operations. Every rule from PHASE_03_DATABASE_PLAN
/// ("Integrity rules") is enforced here, not in widgets.
class AccountService {
  AccountService({
    required RecordStore<Account> accounts,
    required RecordStore<AccountMovement> movements,
    required Future<List<FinancialTransaction>> Function() transactions,
    required Future<List<Debt>> Function() debts,
    required String Function() generateId,
    DateTime Function()? now,
    Future<void> Function(String accountId)? clearReferences,
  }) : _clearReferences = clearReferences,
       _accounts = accounts,
       _movements = movements,
       _transactions = transactions,
       _debts = debts,
       _generateId = generateId,
       _now = now ?? DateTime.now;

  final RecordStore<Account> _accounts;
  final RecordStore<AccountMovement> _movements;
  final Future<List<FinancialTransaction>> Function() _transactions;
  final Future<List<Debt>> Function() _debts;
  final String Function() _generateId;
  final DateTime Function() _now;

  /// Clears optional pointers to a deleted account (category defaults,
  /// bill accounts, goal "kept in"), so nothing dangles.
  final Future<void> Function(String accountId)? _clearReferences;

  /// Creates the default cash account on an install that has none.
  Future<void> ensureDefaultAccount({required String cashName}) async {
    final existing = await _accounts.getAll();
    if (existing.isNotEmpty) {
      return;
    }
    final now = _now();
    await _accounts.save(
      Account(
        id: LegacyAccountIds.cash,
        name: cashName,
        kind: AccountKind.cash,
        presetId: 'cash',
        openingBalance: Money.zero,
        colorValue: 0xFF2A9D8F,
        iconKey: 'payments',
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  /// Creates (when [id] is null) or updates an account.
  Future<Account> saveAccount({
    required String name,
    required AccountKind kind,
    required Money openingBalance,
    required int colorValue,
    required String iconKey,
    String? id,
    String? presetId,
    Money? creditLimit,
    bool includeInTotal = true,
    String? note,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > maxAccountNameLength) {
      throw const AccountValidationException(AccountFailureReason.invalidName);
    }
    if (openingBalance.abs() > Money.maxInput ||
        (creditLimit != null &&
            (creditLimit.isNegative || creditLimit > Money.maxInput))) {
      throw const AccountValidationException(
        AccountFailureReason.invalidAmount,
      );
    }
    final now = _now();
    final all = await _accounts.getAll();
    final existing = id == null ? null : _find(all, id);
    final limit = kind == AccountKind.creditCard ? creditLimit : null;
    final account = existing == null
        ? Account(
            id: id ?? _generateId(),
            name: trimmed,
            kind: kind,
            presetId: presetId,
            openingBalance: openingBalance,
            creditLimit: limit,
            colorValue: colorValue,
            iconKey: iconKey,
            sortOrder: all.length,
            includeInTotal: includeInTotal,
            note: _blankToNull(note),
            createdAt: now,
            updatedAt: now,
          )
        : existing.copyWith(
            name: trimmed,
            kind: kind,
            presetId: presetId,
            clearPresetId: presetId == null,
            openingBalance: openingBalance,
            creditLimit: limit,
            clearCreditLimit: limit == null,
            colorValue: colorValue,
            iconKey: iconKey,
            includeInTotal: includeInTotal,
            note: _blankToNull(note),
            clearNote: _blankToNull(note) == null,
            updatedAt: now,
          );
    await _accounts.save(account);
    return account;
  }

  /// Archives or restores an account. History stays intact.
  Future<void> setArchived(String id, {required bool archived}) async {
    final account = _find(await _accounts.getAll(), id);
    if (account == null) {
      throw const AccountValidationException(
        AccountFailureReason.unknownAccount,
      );
    }
    await _accounts.save(
      account.copyWith(isArchived: archived, updatedAt: _now()),
    );
  }

  /// Deletes an account only when nothing references it.
  Future<void> deleteAccount(String id) async {
    if (await _isInUse(id)) {
      throw const AccountValidationException(
        AccountFailureReason.accountInUse,
      );
    }
    await _clearReferences?.call(id);
    await _accounts.delete(id);
  }

  /// Moves money between two of the user's own accounts. Never counted as
  /// income or expense.
  Future<void> recordTransfer({
    required String fromAccountId,
    required String toAccountId,
    required Money amount,
    required DateTime date,
    String? note,
    String? id,
  }) async {
    if (amount < Money.minInput || amount > Money.maxInput) {
      throw const AccountValidationException(
        AccountFailureReason.invalidAmount,
      );
    }
    if (fromAccountId == toAccountId) {
      throw const AccountValidationException(AccountFailureReason.sameAccount);
    }
    final all = await _accounts.getAll();
    await _requireActive(all, fromAccountId, allowArchived: id != null);
    await _requireActive(all, toAccountId, allowArchived: id != null);
    await _saveMovement(
      id: id,
      kind: MovementKind.transfer,
      amount: amount,
      from: fromAccountId,
      to: toAccountId,
      date: date,
      note: note,
    );
  }

  /// Records an adjustment so [accountId] shows [actualBalance], given its
  /// [currentBalance]. Returns `false` when the balances already match.
  Future<bool> reconcile({
    required String accountId,
    required Money currentBalance,
    required Money actualBalance,
    required DateTime date,
    String? reason,
  }) async {
    if (actualBalance.abs() > Money.maxInput) {
      throw const AccountValidationException(
        AccountFailureReason.invalidAmount,
      );
    }
    await _requireActive(await _accounts.getAll(), accountId);
    final difference = actualBalance - currentBalance;
    if (difference.isZero) {
      return false;
    }
    await _saveMovement(
      kind: MovementKind.adjustment,
      amount: difference.abs(),
      from: difference.isNegative ? accountId : null,
      to: difference.isNegative ? null : accountId,
      date: date,
      note: reason,
    );
    return true;
  }

  Future<void> deleteMovement(String id) => _movements.delete(id);

  Future<void> restoreMovement(AccountMovement movement) =>
      _movements.save(movement);

  Future<void> _saveMovement({
    required MovementKind kind,
    required Money amount,
    required DateTime date,
    String? id,
    String? from,
    String? to,
    String? note,
  }) async {
    final now = _now();
    DateTime createdAt = now;
    if (id != null) {
      for (final movement in await _movements.getAll()) {
        if (movement.id == id) {
          createdAt = movement.createdAt;
        }
      }
    }
    await _movements.save(
      AccountMovement(
        id: id ?? _generateId(),
        kind: kind,
        amount: amount,
        fromAccountId: from,
        toAccountId: to,
        date: date,
        note: _blankToNull(note),
        createdAt: createdAt,
        updatedAt: now,
      ),
    );
  }

  Future<bool> _isInUse(String id) async {
    if ((await _transactions()).any((t) => t.accountId == id)) {
      return true;
    }
    if ((await _movements.getAll()).any(
      (m) => m.fromAccountId == id || m.toAccountId == id,
    )) {
      return true;
    }
    return (await _debts()).any(
      (debt) => debt.entries.any((entry) => entry.accountId == id),
    );
  }

  Future<void> _requireActive(
    List<Account> all,
    String id, {
    bool allowArchived = false,
  }) async {
    final account = _find(all, id);
    if (account == null) {
      throw const AccountValidationException(
        AccountFailureReason.unknownAccount,
      );
    }
    if (account.isArchived && !allowArchived) {
      throw const AccountValidationException(
        AccountFailureReason.archivedAccount,
      );
    }
  }

  Account? _find(List<Account> all, String id) {
    for (final account in all) {
      if (account.id == id) {
        return account;
      }
    }
    return null;
  }
}

String? _blankToNull(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
