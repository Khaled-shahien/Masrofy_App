import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/datasources/transactions/transaction_local_data_source.dart';
import 'package:masrofy/data/repositories/transaction_repository_impl.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/value_objects/money.dart';

void main() {
  test('saves, sorts, watches, and deletes local transactions', () async {
    final dataSource = InMemoryTransactionLocalDataSource();
    addTearDown(dataSource.close);
    final repository = TransactionRepositoryImpl(localDataSource: dataSource);

    final snapshots = <List<FinancialTransaction>>[];
    final subscription = repository.watchTransactions().listen(snapshots.add);
    addTearDown(subscription.cancel);

    final older = _transaction(id: 'older', date: DateTime(2026, 7, 10));
    final newer = _transaction(id: 'newer', date: DateTime(2026, 7, 11));
    await repository.saveTransaction(older);
    await repository.saveTransaction(newer);

    final transactions = await repository.getTransactions();
    expect(transactions.map((transaction) => transaction.id), [
      'newer',
      'older',
    ]);

    await repository.deleteTransaction('newer');
    final remaining = await repository.getTransactions();
    expect(remaining.single.id, 'older');
    expect(snapshots, isNotEmpty);
  });

  test('orders same-day transactions by creation time', () async {
    final day = DateTime(2026, 7, 10);
    final dataSource = InMemoryTransactionLocalDataSource();
    addTearDown(dataSource.close);
    final repository = TransactionRepositoryImpl(localDataSource: dataSource);
    for (final (id, hour) in [('a', 9), ('c', 18), ('b', 12)]) {
      await repository.saveTransaction(
        _transaction(
          id: id,
          date: day,
          createdAt: day.add(Duration(hours: hour)),
        ),
      );
    }

    final ids = (await repository.getTransactions()).map((t) => t.id);
    expect(ids, ['c', 'b', 'a']);
  });
}

FinancialTransaction _transaction({
  required String id,
  required DateTime date,
  DateTime? createdAt,
}) {
  return FinancialTransaction(
    id: id,
    type: TransactionType.expense,
    amount: Money.fromMajor(50),
    categoryId: 'expense_other',
    date: date,
    createdAt: createdAt ?? date,
    updatedAt: createdAt ?? date,
  );
}
