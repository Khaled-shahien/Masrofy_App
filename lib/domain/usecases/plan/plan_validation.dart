import '../../entities/account.dart';
import '../../value_objects/money.dart';

/// Why a debts, goals or bills operation was rejected.
enum PlanFailureReason {
  invalidName,
  invalidAmount,
  amountTooHigh,

  /// Removing the entry would leave more repaid than was owed.
  entryHasRepayments,
  unknownAccount,
  archivedAccount,
  unknownCategory,
  invalidSchedule,
  notFound,
}

class PlanValidationException implements Exception {
  const PlanValidationException(this.reason);

  final PlanFailureReason reason;

  @override
  String toString() => 'PlanValidationException($reason)';
}

/// Longest allowed name for a person, goal or bill.
const maxPlanNameLength = 60;

String requireName(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty || trimmed.length > maxPlanNameLength) {
    throw const PlanValidationException(PlanFailureReason.invalidName);
  }
  return trimmed;
}

void requireAmount(Money amount) {
  if (amount < Money.minInput || amount > Money.maxInput) {
    throw const PlanValidationException(PlanFailureReason.invalidAmount);
  }
}

/// [accountId] must be null or an existing, active account.
void requireUsableAccount(String? accountId, Iterable<Account> accounts) {
  if (accountId == null) {
    return;
  }
  for (final account in accounts) {
    if (account.id == accountId) {
      if (account.isArchived) {
        throw const PlanValidationException(PlanFailureReason.archivedAccount);
      }
      return;
    }
  }
  throw const PlanValidationException(PlanFailureReason.unknownAccount);
}

String? blankToNull(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
