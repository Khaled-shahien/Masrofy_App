import '../../entities/financial_transaction.dart';
import '../../repositories/transaction_repository.dart';

/// Puts back a transaction exactly as it was (same id and timestamps), used
/// to undo a deletion.
class RestoreTransaction {
  const RestoreTransaction(this._repository);

  final TransactionRepository _repository;

  Future<void> call(FinancialTransaction transaction) =>
      _repository.saveTransaction(transaction);
}
