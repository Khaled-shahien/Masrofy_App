import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/catalog/default_category_catalog.dart';
import 'package:masrofy/data/datasources/categories/category_local_data_source.dart';
import 'package:masrofy/data/datasources/transactions/transaction_local_data_source.dart';
import 'package:masrofy/data/models/category_model.dart';
import 'package:masrofy/data/models/financial_transaction_model.dart';
import 'package:masrofy/data/repositories/category_repository_impl.dart';
import 'package:masrofy/data/repositories/transaction_repository_impl.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/report_filter.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/repositories/transaction_repository.dart';
import 'package:masrofy/domain/usecases/reports/build_report.dart';
import 'package:masrofy/domain/usecases/transactions/save_split_transaction.dart';
import 'package:masrofy/domain/usecases/transactions/save_transaction.dart';
import 'package:masrofy/domain/value_objects/money.dart';

void main() {
  final now = DateTime(2026, 11, 18, 12);
  late TransactionRepositoryImpl repository;
  late SaveSplitTransaction save;

  setUp(() {
    repository = TransactionRepositoryImpl(
      localDataSource: InMemoryTransactionLocalDataSource(),
    );
    save = SaveSplitTransaction(
      repository: repository,
      categoryRepository: CategoryRepositoryImpl(
        localDataSource: InMemoryCategoryLocalDataSource(
          defaultCategories.map(CategoryModel.fromDomain),
        ),
      ),
      generateId: () => 'g1',
      now: () => now,
    );
  });

  SaveSplitInput input(List<(String, int)> parts, {String? groupId}) =>
      SaveSplitInput(
        parts: [
          for (final (category, minor) in parts)
            SplitPart(categoryId: category, amount: Money.minor(minor)),
        ],
        date: DateTime(2026, 11, 18),
        groupId: groupId,
        accountId: 'acc_cash',
        note: ' Carrefour ',
      );

  test('one purchase becomes ordinary expenses that reports count', () async {
    await save(
      input([('expense_food_drink', 70000), ('expense_household', 30050)]),
    );
    final saved = await repository.getTransactions();
    expect(saved, hasLength(2));
    expect(saved.map((t) => t.splitGroupId).toSet(), {'split_g1'});
    expect(saved.map((t) => t.id).toSet(), {'split_g1_p0', 'split_g1_p1'});
    expect(saved.every((t) => t.note == 'Carrefour'), isTrue);
    expect(saved.every((t) => t.accountId == 'acc_cash'), isTrue);

    final report = BuildReport(now: () => now)(
      transactions: saved,
      filter: const ReportFilter(),
    );
    expect(report.summary.totalExpense, const Money.minor(100050));
    expect(
      report.categorySummaries.map((c) => (c.categoryId, c.expenseAmount)),
      containsAll([
        ('expense_food_drink', const Money.minor(70000)),
        ('expense_household', const Money.minor(30050)),
      ]),
    );
  });

  test('editing rewrites the parts and drops removed ones', () async {
    await save(
      input([
        ('expense_food_drink', 100),
        ('expense_household', 200),
        ('expense_personal_care', 300),
      ]),
    );
    await save(
      input([
        ('expense_food_drink', 400),
        ('expense_household', 200),
      ], groupId: 'split_g1'),
    );
    final saved = await repository.getTransactions();
    expect(saved, hasLength(2));
    expect(
      Money.sum(saved.map((t) => t.amount)),
      const Money.minor(600),
    );
  });

  test('rejects one part, income categories and bad amounts', () async {
    Matcher fails(TransactionValidationFailureReason reason) => throwsA(
      isA<TransactionValidationException>().having(
        (e) => e.reason,
        'reason',
        reason,
      ),
    );
    await expectLater(
      save(input([('expense_food_drink', 100)])),
      fails(TransactionValidationFailureReason.invalidAmount),
    );
    await expectLater(
      save(input([('expense_food_drink', 100), ('income_salary', 100)])),
      fails(TransactionValidationFailureReason.categoryTypeMismatch),
    );
    await expectLater(
      save(input([('expense_food_drink', 100), ('expense_household', 0)])),
      fails(TransactionValidationFailureReason.invalidAmount),
    );
    await expectLater(
      save(input([('expense_food_drink', 100), ('nope', 100)])),
      fails(TransactionValidationFailureReason.unknownCategory),
    );
    expect(await repository.getTransactions(), isEmpty);
  });

  test(
    'split parts round-trip through storage; a split refund is invalid',
    () async {
      await save(
        input([('expense_food_drink', 100), ('expense_household', 200)]),
      );
      final part = (await repository.getTransactions()).first;
      final json = FinancialTransactionModel.fromDomain(part).toJson();
      expect(json['splitGroupId'], 'split_g1');
      expect(FinancialTransactionModel.fromJson(json).toDomain(), part);
      expect(
        () => FinancialTransactionModel.fromJson({...json, 'isRefund': true}),
        throwsFormatException,
      );
    },
  );

  test('splitting an existing entry replaces it in the same save', () async {
    await repository.saveTransaction(
      _single('single-1', now),
    );
    await save(
      SaveSplitInput(
        parts: [
          const SplitPart(
            categoryId: 'expense_food_drink',
            amount: Money.minor(700),
          ),
          const SplitPart(
            categoryId: 'expense_household',
            amount: Money.minor(300),
          ),
        ],
        date: DateTime(2026, 11, 18),
        replacesId: 'single-1',
      ),
    );
    expect((await repository.getTransactions()).map((t) => t.id).toSet(), {
      'split_g1_p0',
      'split_g1_p1',
    });
  });

  test('if the original cannot be removed, the new parts are removed '
      'so nothing is counted twice', () async {
    final failing = _FailingDeleteRepository(
      TransactionRepositoryImpl(
        localDataSource: InMemoryTransactionLocalDataSource(),
      ),
      failId: 'single-1',
    );
    await failing.saveTransaction(_single('single-1', now));
    final split = SaveSplitTransaction(
      repository: failing,
      categoryRepository: CategoryRepositoryImpl(
        localDataSource: InMemoryCategoryLocalDataSource(
          defaultCategories.map(CategoryModel.fromDomain),
        ),
      ),
      generateId: () => 'g1',
      now: () => now,
    );
    await expectLater(
      split(
        SaveSplitInput(
          parts: [
            const SplitPart(
              categoryId: 'expense_food_drink',
              amount: Money.minor(700),
            ),
            const SplitPart(
              categoryId: 'expense_household',
              amount: Money.minor(300),
            ),
          ],
          date: DateTime(2026, 11, 18),
          replacesId: 'single-1',
        ),
      ),
      throwsA(isA<StateError>()),
    );
    expect((await failing.getTransactions()).map((t) => t.id), ['single-1']);
  });
}

FinancialTransaction _single(String id, DateTime now) => FinancialTransaction(
  id: id,
  type: TransactionType.expense,
  amount: const Money.minor(1000),
  categoryId: 'expense_food_drink',
  date: DateTime(2026, 11, 18),
  createdAt: now,
  updatedAt: now,
);

class _FailingDeleteRepository implements TransactionRepository {
  _FailingDeleteRepository(this._inner, {required this.failId});

  final TransactionRepository _inner;
  final String failId;

  @override
  Future<void> deleteTransaction(String id) {
    if (id == failId) {
      throw StateError('disk full');
    }
    return _inner.deleteTransaction(id);
  }

  @override
  Future<List<FinancialTransaction>> getTransactions() =>
      _inner.getTransactions();

  @override
  Future<void> saveTransaction(FinancialTransaction transaction) =>
      _inner.saveTransaction(transaction);

  @override
  Future<void> saveTransactions(Iterable<FinancialTransaction> transactions) =>
      _inner.saveTransactions(transactions);

  @override
  Stream<List<FinancialTransaction>> watchTransactions() =>
      _inner.watchTransactions();
}
