import '../../../core/diagnostics/app_logger.dart';
import '../../../domain/usecases/plan/plan_validation.dart';
import '../../../domain/usecases/transactions/save_transaction.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Why a debts, goals or bills operation failed; mapped to localized text.
enum PlanFailure {
  load,
  save,
  invalidName,
  invalidAmount,
  amountTooHigh,
  entryHasRepayments,
  unknownAccount,
  archivedAccount,
  unknownCategory,
  invalidSchedule,
}

enum PlanStatus { loading, ready, failure }

/// Runs [action], logging unexpected errors without financial details and
/// reporting the typed failure through [onFailure].
Future<T?> runPlanAction<T>(
  String area,
  Future<T> Function() action,
  void Function(PlanFailure failure) onFailure,
) async {
  try {
    return await action();
  } on PlanValidationException catch (error) {
    onFailure(switch (error.reason) {
      PlanFailureReason.invalidName => PlanFailure.invalidName,
      PlanFailureReason.invalidAmount => PlanFailure.invalidAmount,
      PlanFailureReason.amountTooHigh => PlanFailure.amountTooHigh,
      PlanFailureReason.entryHasRepayments => PlanFailure.entryHasRepayments,
      PlanFailureReason.unknownAccount => PlanFailure.unknownAccount,
      PlanFailureReason.archivedAccount => PlanFailure.archivedAccount,
      PlanFailureReason.unknownCategory => PlanFailure.unknownCategory,
      PlanFailureReason.invalidSchedule => PlanFailure.invalidSchedule,
      PlanFailureReason.notFound => PlanFailure.save,
    });
    return null;
  } on TransactionValidationException catch (error) {
    onFailure(switch (error.reason) {
      TransactionValidationFailureReason.invalidAmount =>
        PlanFailure.invalidAmount,
      TransactionValidationFailureReason.unknownAccount =>
        PlanFailure.unknownAccount,
      _ => PlanFailure.unknownCategory,
    });
    return null;
  } on Object catch (error, stackTrace) {
    AppLogger.instance.error(
      area,
      error,
      stackTrace: stackTrace,
      context: 'write failed',
    );
    onFailure(PlanFailure.save);
    return null;
  }
}

/// User-facing text for a [PlanFailure].
String localizedPlanFailure(AppLocalizations l10n, PlanFailure failure) {
  return switch (failure) {
    PlanFailure.load => l10n.accountsLoadError,
    PlanFailure.save => l10n.accountFailureSave,
    PlanFailure.invalidName => l10n.debtPersonRequired,
    PlanFailure.invalidAmount => l10n.transactionAmountRequired,
    PlanFailure.amountTooHigh => l10n.transactionAmountRequired,
    PlanFailure.entryHasRepayments => l10n.debtEntryHasRepayments,
    PlanFailure.unknownAccount => l10n.unknownAccount,
    PlanFailure.archivedAccount => l10n.accountFailureArchived,
    PlanFailure.unknownCategory => l10n.transactionCategoryRequired,
    PlanFailure.invalidSchedule => l10n.billOccurrenceLimitInvalid,
  };
}
