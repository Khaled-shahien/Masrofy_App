import '../../domain/entities/financial_transaction.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../datasources/transactions/transaction_local_data_source.dart';
import '../models/financial_transaction_model.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  const TransactionRepositoryImpl({
    required this._localDataSource,
  });

  final TransactionLocalDataSource _localDataSource;

  @override
  Future<List<FinancialTransaction>> getTransactions() async {
    final models = await _localDataSource.getTransactions();
    return _mapAndSort(models);
  }

  @override
  Future<void> saveTransaction(FinancialTransaction transaction) {
    return _localDataSource.saveTransaction(
      FinancialTransactionModel.fromDomain(transaction),
    );
  }

  @override
  Future<void> saveTransactions(Iterable<FinancialTransaction> transactions) {
    return _localDataSource.saveTransactions(
      transactions.map(FinancialTransactionModel.fromDomain),
    );
  }

  @override
  Future<void> deleteTransaction(String id) {
    return _localDataSource.deleteTransaction(id);
  }

  @override
  Stream<List<FinancialTransaction>> watchTransactions() {
    return _localDataSource.watchTransactions().map(_mapAndSort);
  }

  List<FinancialTransaction> _mapAndSort(
    Iterable<FinancialTransactionModel> models,
  ) {
    final transactions = models.map((model) => model.toDomain()).toList();
    // Newest first. Picker dates are midnight, so same-day entries are
    // ordered by creation time (then id) to keep the order stable.
    transactions.sort((left, right) {
      final byDate = right.date.compareTo(left.date);
      if (byDate != 0) {
        return byDate;
      }
      final byCreation = right.createdAt.compareTo(left.createdAt);
      return byCreation != 0 ? byCreation : left.id.compareTo(right.id);
    });
    return List<FinancialTransaction>.unmodifiable(transactions);
  }
}
