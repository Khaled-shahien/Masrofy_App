import 'dart:async';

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
import 'package:masrofy/domain/usecases/transactions/save_split_transaction.dart';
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

  group('more save, split and filter paths', () {
    late TransactionRepositoryImpl repository;
    late CategoryRepositoryImpl categories;

    TransactionsCubit build({
      TransactionRepositoryImpl? repo,
      bool withSplit = true,
      String? deleteFailsFor,
    }) {
      final r = repo ?? repository;
      final c = TransactionsCubit(
        watchTransactions: WatchTransactions(r),
        watchCategories: WatchCategories(categories),
        saveTransaction: SaveTransaction(
          repository: r,
          categoryRepository: categories,
        ),
        deleteTransaction: _DeleteExcept(r, deleteFailsFor),
        restoreTransaction: RestoreTransaction(r),
        saveSplit: withSplit
            ? SaveSplitTransaction(
                repository: r,
                categoryRepository: categories,
                generateId: () => 'g1',
              )
            : null,
      );
      addTearDown(c.close);
      return c;
    }

    Future<void> ready(TransactionsCubit c, int count) async {
      final done = c.stream.firstWhere(
        (s) =>
            s.status == TransactionsStatus.ready &&
            s.transactions.length == count &&
            s.categories.isNotEmpty,
      );
      c.load();
      await done;
    }

    SaveTransactionInput input({
      TransactionType type = TransactionType.expense,
      int pounds = 10,
      String categoryId = 'food',
      bool isRefund = false,
    }) => SaveTransactionInput(
      type: type,
      amount: Money.fromMajor(pounds),
      categoryId: categoryId,
      date: DateTime(2026, 7, 12),
      isRefund: isRefund,
    );

    SaveSplitInput split(List<(String, int)> parts) => SaveSplitInput(
      parts: [
        for (final (category, pounds) in parts)
          SplitPart(categoryId: category, amount: Money.fromMajor(pounds)),
      ],
      date: DateTime(2026, 7, 12),
    );

    setUp(() {
      repository = TransactionRepositoryImpl(
        localDataSource: transactionDataSource,
      );
      categories = CategoryRepositoryImpl(localDataSource: categoryDataSource);
    });

    test('maps every validation reason and saves valid input', () async {
      final c = build();
      final cases = {
        input(pounds: 0): TransactionsFailure.invalidAmount,
        input(categoryId: ' '): TransactionsFailure.missingCategory,
        input(categoryId: 'salary'): TransactionsFailure.categoryTypeMismatch,
        input(
          type: TransactionType.income,
          categoryId: 'salary',
          isRefund: true,
        ): TransactionsFailure.categoryTypeMismatch,
      };
      for (final MapEntry(key: value, value: failure) in cases.entries) {
        expect(await c.save(value), isFalse);
        expect(c.state.failure, failure);
      }
      expect(await c.save(input()), isTrue);
      expect(c.state.failure, isNull);
      expect(await transactionDataSource.getTransactions(), hasLength(3));
    });

    test('a storage error while saving or undoing is a save failure', () async {
      final c = build(
        repo: TransactionRepositoryImpl(
          localDataSource: _FailingTransactionDataSource(),
        ),
      );
      expect(await c.save(input()), isFalse);
      expect(c.state.failure, TransactionsFailure.save);
      expect(c.state.isSaving, isFalse);

      expect(await c.saveSplit(split([('food', 1), ('food', 2)])), isFalse);
      expect(c.state.failure, TransactionsFailure.save);

      await c.undoDelete(
        _transaction(
          id: 'x',
          type: TransactionType.expense,
          categoryId: 'food',
          note: 'n',
          accountId: LegacyAccountIds.cash,
        ),
      );
      expect(c.state.failure, TransactionsFailure.save);
    });

    test('splits, deletes all parts together and undoes it', () async {
      final c = build();
      await ready(c, 2);

      expect(await c.saveSplit(split([('food', 0), ('food', 5)])), isFalse);
      expect(c.state.failure, TransactionsFailure.invalidAmount);
      expect(await c.saveSplit(split([('salary', 1), ('food', 1)])), isFalse);
      expect(c.state.failure, TransactionsFailure.categoryTypeMismatch);
      expect(await c.saveSplit(split([('nope', 1), ('food', 1)])), isFalse);
      expect(c.state.failure, TransactionsFailure.unknownCategory);

      final parts = c.stream.firstWhere((s) => s.transactions.length == 4);
      expect(await c.saveSplit(split([('food', 30), ('food', 20)])), isTrue);
      await parts;

      final deleted = await c.deleteWithParts('split_g1_p1');
      expect(deleted.map((t) => t.id).toSet(), {'split_g1_p0', 'split_g1_p1'});
      expect(await transactionDataSource.getTransactions(), hasLength(2));
      expect(await c.deleteWithParts('missing'), isEmpty);

      await c.undoDeleteAll(deleted);
      expect(await transactionDataSource.getTransactions(), hasLength(4));
    });

    test('a split that cannot be fully deleted is put back whole', () async {
      final c = build(deleteFailsFor: 'split_g1_p1');
      await ready(c, 2);
      final parts = c.stream.firstWhere((s) => s.transactions.length == 4);
      expect(await c.saveSplit(split([('food', 30), ('food', 20)])), isTrue);
      await parts;

      expect(await c.deleteWithParts('split_g1_p0'), isEmpty);
      expect(c.state.failure, TransactionsFailure.delete);
      expect(
        (await transactionDataSource.getTransactions()).map((t) => t.id),
        containsAll(['split_g1_p0', 'split_g1_p1']),
      );
    });

    test('is not ready before both transactions and categories load', () async {
      final slow = StreamController<List<FinancialTransaction>>();
      addTearDown(slow.close);
      final c = TransactionsCubit(
        watchTransactions: _StreamTransactions(repository, slow.stream),
        watchCategories: WatchCategories(categories),
        saveTransaction: SaveTransaction(
          repository: repository,
          categoryRepository: categories,
        ),
        deleteTransaction: DeleteTransaction(repository),
        restoreTransaction: RestoreTransaction(repository),
      );
      addTearDown(c.close);
      c.load();
      await pumpEventQueue();
      // Used to flash "no transactions yet" at people with years of history.
      expect(c.state.status, TransactionsStatus.loading);

      slow.add(const []);
      await pumpEventQueue();
      expect(c.state.status, TransactionsStatus.ready);
    });

    test('without a split use case, splitting reports false', () async {
      final c = build(withSplit: false);
      expect(await c.saveSplit(split([('food', 1), ('food', 2)])), isFalse);
    });

    test('each filter narrows the list and clearFilters resets it', () async {
      final c = build();
      await ready(c, 2);
      List<String> ids() =>
          c.state.filteredTransactions.map((t) => t.id).toList();

      c.setCategoryFilter('food');
      expect(ids(), ['food-1']);
      c.setCategoryFilter(null);

      c.setAccountFilter(LegacyAccountIds.instaPay);
      expect(ids(), ['salary-1']);
      c.setAccountFilter(null);

      c.setAmountRange(minAmount: Money.fromMajor(500));
      expect(ids(), ['salary-1']);
      c.setAmountRange(maxAmount: Money.fromMajor(500));
      expect(ids(), ['food-1']);
      c.setAmountRange();

      c.setDateRange(startDate: DateTime(2026, 8));
      expect(ids(), isEmpty);
      c.setDateRange(endDate: DateTime(2026, 8));
      expect(ids(), hasLength(2));
      c.setDateRange();

      c.setHasPersonName(true);
      expect(ids(), isEmpty);
      c.setHasPersonName(null);
      c.setHasNote(true);
      expect(ids(), hasLength(2));
      c.setHasNote(null);

      c.setSearchLabels({'food': 'Food'});
      c.setTypeFilter(TransactionType.income);
      expect(ids(), ['salary-1']);
      c.clearFilters();
      expect(ids(), hasLength(2));
      expect(c.state.filter.type, isNull);
    });
  });
}

class _FailingTransactionDataSource extends InMemoryTransactionLocalDataSource {
  @override
  Stream<List<FinancialTransactionModel>> watchTransactions() =>
      Stream.error(const FormatException('corrupt'));

  @override
  Future<void> deleteTransaction(String id) =>
      Future.error(const FormatException('corrupt'));

  @override
  Future<void> saveTransaction(FinancialTransactionModel transaction) =>
      Future.error(const FormatException('corrupt'));

  @override
  Future<void> saveTransactions(
    Iterable<FinancialTransactionModel> transactions,
  ) => Future.error(const FormatException('corrupt'));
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

class _DeleteExcept extends DeleteTransaction {
  const _DeleteExcept(super.repository, this.failingId);

  final String? failingId;

  @override
  Future<void> call(String id) =>
      id == failingId ? throw StateError('disk full') : super.call(id);
}

class _StreamTransactions extends WatchTransactions {
  const _StreamTransactions(super.repository, this.stream);

  final Stream<List<FinancialTransaction>> stream;

  @override
  Stream<List<FinancialTransaction>> call() => stream;
}
