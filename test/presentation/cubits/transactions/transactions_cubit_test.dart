import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/datasources/categories/category_local_data_source.dart';
import 'package:masrofy/data/datasources/transactions/transaction_local_data_source.dart';
import 'package:masrofy/data/models/category_model.dart';
import 'package:masrofy/data/models/financial_transaction_model.dart';
import 'package:masrofy/data/repositories/category_repository_impl.dart';
import 'package:masrofy/data/repositories/transaction_repository_impl.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/category.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/categories/watch_categories.dart';
import 'package:masrofy/domain/usecases/transactions/delete_transaction.dart';
import 'package:masrofy/domain/usecases/transactions/restore_transaction.dart';
import 'package:masrofy/domain/usecases/transactions/save_transaction.dart';
import 'package:masrofy/domain/usecases/transactions/watch_transactions.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/presentation/cubits/transactions/transactions_cubit.dart';
import 'package:masrofy/presentation/cubits/transactions/transactions_state.dart';

void main() {
  late InMemoryCategoryLocalDataSource categoryDataSource;
  late InMemoryTransactionLocalDataSource transactionDataSource;
  late TransactionsCubit cubit;

  setUp(() {
    categoryDataSource = InMemoryCategoryLocalDataSource([
      CategoryModel.fromDomain(_category('food', TransactionType.expense)),
      CategoryModel.fromDomain(_category('salary', TransactionType.income)),
    ]);
    transactionDataSource = InMemoryTransactionLocalDataSource([
      FinancialTransactionModel.fromDomain(
        _transaction(
          id: 'food-1',
          type: TransactionType.expense,
          categoryId: 'food',
          note: 'Groceries',
          accountId: LegacyAccountIds.cash,
        ),
      ),
      FinancialTransactionModel.fromDomain(
        _transaction(
          id: 'salary-1',
          type: TransactionType.income,
          categoryId: 'salary',
          note: 'July salary',
          accountId: LegacyAccountIds.instaPay,
        ),
      ),
    ]);
    final categoryRepository = CategoryRepositoryImpl(
      localDataSource: categoryDataSource,
    );
    final transactionRepository = TransactionRepositoryImpl(
      localDataSource: transactionDataSource,
    );
    cubit = TransactionsCubit(
      watchTransactions: WatchTransactions(transactionRepository),
      watchCategories: WatchCategories(categoryRepository),
      saveTransaction: SaveTransaction(
        repository: transactionRepository,
        categoryRepository: categoryRepository,
      ),
      deleteTransaction: DeleteTransaction(transactionRepository),
      restoreTransaction: RestoreTransaction(transactionRepository),
    );
  });

  tearDown(() async {
    await cubit.close();
    await categoryDataSource.close();
    await transactionDataSource.close();
  });

  test('loads filtered transactions and applies type filters', () async {
    final ready = cubit.stream.firstWhere(
      (state) =>
          state.status == TransactionsStatus.ready &&
          state.transactions.length == 2,
    );
    cubit.load();
    await ready;

    cubit.setTypeFilter(TransactionType.expense);

    expect(cubit.state.filteredTransactions, hasLength(1));
    expect(cubit.state.filteredTransactions.single.id, 'food-1');
  });

  test('debounces local search', () async {
    final ready = cubit.stream.firstWhere(
      (state) =>
          state.status == TransactionsStatus.ready &&
          state.transactions.length == 2,
    );
    cubit.load();
    await ready;

    cubit.updateSearchQuery('salary');
    expect(cubit.state.filter.query, isEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 350));

    expect(cubit.state.filter.query, 'salary');
    expect(cubit.state.filteredTransactions.single.id, 'salary-1');
  });

  test('delete returns the removed transaction and undo restores it', () async {
    final ready = cubit.stream.firstWhere(
      (state) => state.transactions.length == 2,
    );
    cubit.load();
    await ready;
    final original = cubit.state.transactions.firstWhere(
      (transaction) => transaction.id == 'food-1',
    );

    final deleted = await cubit.delete('food-1');
    expect(deleted, original);
    expect(await transactionDataSource.getTransactions(), hasLength(1));

    await cubit.undoDelete(deleted!);
    final restored = (await transactionDataSource.getTransactions())
        .singleWhere((model) => model.id == 'food-1')
        .toDomain();
    expect(restored, original, reason: 'same id, amount and timestamps');
  });

  test('maps validation errors to typed failures', () async {
    cubit.load();

    final saved = await cubit.save(
      SaveTransactionInput(
        type: TransactionType.expense,
        amount: Money.fromMajor(10),
        categoryId: 'missing',
        date: DateTime(2026, 7, 12),
      ),
    );

    expect(saved, isFalse);
    expect(cubit.state.failure, TransactionsFailure.unknownCategory);
    expect(cubit.state.isSaving, isFalse);
  });

  test('reports a typed load failure when storage cannot be read', () async {
    final failing = _FailingTransactionDataSource();
    final repository = TransactionRepositoryImpl(localDataSource: failing);
    final categoryRepository = CategoryRepositoryImpl(
      localDataSource: categoryDataSource,
    );
    final failingCubit = TransactionsCubit(
      watchTransactions: WatchTransactions(repository),
      watchCategories: WatchCategories(categoryRepository),
      saveTransaction: SaveTransaction(
        repository: repository,
        categoryRepository: categoryRepository,
      ),
      deleteTransaction: DeleteTransaction(repository),
      restoreTransaction: RestoreTransaction(repository),
    );
    addTearDown(failingCubit.close);

    final failed = failingCubit.stream.firstWhere(
      (state) => state.status == TransactionsStatus.failure,
    );
    failingCubit.load();
    final state = await failed;

    expect(state.failure, TransactionsFailure.load);

    await failingCubit.delete('food-1');
    expect(failingCubit.state.failure, TransactionsFailure.delete);
  });
}

class _FailingTransactionDataSource extends InMemoryTransactionLocalDataSource {
  @override
  Stream<List<FinancialTransactionModel>> watchTransactions() =>
      Stream.error(const FormatException('corrupt'));

  @override
  Future<void> deleteTransaction(String id) =>
      Future.error(const FormatException('corrupt'));
}

Category _category(String id, TransactionType type) {
  return Category(
    id: id,
    type: type,
    name: id,
    localizationKey: null,
    iconKey: 'category',
    colorValue: 0xFF2A9D8F,
    sortOrder: 0,
  );
}

FinancialTransaction _transaction({
  required String id,
  required TransactionType type,
  required String categoryId,
  required String note,
  required String accountId,
}) {
  return FinancialTransaction(
    id: id,
    type: type,
    amount: Money.fromMajor(type == TransactionType.expense ? 120 : 1000),
    categoryId: categoryId,
    accountId: accountId,
    note: note,
    date: DateTime(2026, 7, 10),
    createdAt: DateTime(2026, 7, 10),
    updatedAt: DateTime(2026, 7, 10),
  );
}
