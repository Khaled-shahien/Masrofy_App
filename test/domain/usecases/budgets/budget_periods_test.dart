import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/datasources/budgets/budget_local_data_source.dart';
import 'package:masrofy/data/datasources/categories/category_local_data_source.dart';
import 'package:masrofy/data/models/budget_model.dart';
import 'package:masrofy/data/repositories/budget_repository_impl.dart';
import 'package:masrofy/data/repositories/category_repository_impl.dart';
import 'package:masrofy/domain/entities/budget.dart';
import 'package:masrofy/domain/entities/budget_period.dart';
import 'package:masrofy/domain/entities/category.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/budgets/budget_usecase_exception.dart';
import 'package:masrofy/domain/usecases/budgets/calculate_budget_progress.dart';
import 'package:masrofy/domain/usecases/budgets/save_budget.dart';
import 'package:masrofy/domain/value_objects/money.dart';

const _nov = BudgetPeriod(year: 2026, month: 11);
final _created = DateTime(2026, 11);

Budget _weekly({DateTime? start}) => Budget(
  id: 'w',
  categoryId: 'food',
  amount: const Money.minor(50000),
  period: _nov,
  cadence: BudgetCadence.weekly,
  startDate: start ?? DateTime(2026, 11, 7), // a Saturday
  createdAt: _created,
  updatedAt: _created,
);

Budget _custom(DateTime from, DateTime to) => Budget(
  id: 'c',
  categoryId: 'food',
  amount: const Money.minor(300000),
  period: BudgetPeriod.fromDate(from),
  cadence: BudgetCadence.custom,
  startDate: from,
  endDate: to,
  createdAt: _created,
  updatedAt: _created,
);

FinancialTransaction _spend(String id, DateTime date, int minor) =>
    FinancialTransaction(
      id: id,
      type: TransactionType.expense,
      amount: Money.minor(minor),
      categoryId: 'food',
      date: date,
      createdAt: date,
      updatedAt: date,
    );

void main() {
  group('windows', () {
    test('weekly budgets use the reference week, never before the start', () {
      final budget = _weekly();
      final window = budget.windowFor(
        DateTime(2026, 11, 18, 22),
        firstWeekday: DateTime.saturday,
      );
      expect(window.start, DateTime(2026, 11, 14));
      expect(window.lastDay, DateTime(2026, 11, 20));
      // Viewing a day before the first week shows the first week.
      expect(
        budget
            .windowFor(DateTime(2026, 10), firstWeekday: DateTime.saturday)
            .start,
        DateTime(2026, 11, 7),
      );
    });

    test('which months a budget appears in', () {
      final weekly = _weekly();
      expect(
        weekly.appliesToMonth(const BudgetPeriod(year: 2026, month: 10)),
        isFalse,
      );
      expect(weekly.appliesToMonth(_nov), isTrue);
      expect(
        weekly.appliesToMonth(const BudgetPeriod(year: 2027, month: 3)),
        isTrue,
      );

      // A trip from 28 Nov to 3 Dec shows in both months only.
      final trip = _custom(DateTime(2026, 11, 28), DateTime(2026, 12, 3));
      expect(trip.appliesToMonth(_nov), isTrue);
      expect(
        trip.appliesToMonth(const BudgetPeriod(year: 2026, month: 12)),
        isTrue,
      );
      expect(
        trip.appliesToMonth(const BudgetPeriod(year: 2027, month: 1)),
        isFalse,
      );
    });

    test('progress counts only the window, refunds included', () {
      final progress = const CalculateBudgetProgress()(
        budgets: [
          _weekly(),
          _custom(DateTime(2026, 11, 28), DateTime(2026, 12, 3)),
        ],
        transactions: [
          _spend('a', DateTime(2026, 11, 13), 10000), // previous week
          _spend('b', DateTime(2026, 11, 14), 20000), // this week
          _spend('c', DateTime(2026, 11, 20, 23), 5000), // this week
          _spend('d', DateTime(2026, 12, 3), 7000), // end of trip
          _spend('e', DateTime(2026, 12, 4), 9000), // after trip
        ],
        reference: DateTime(2026, 11, 18),
        firstWeekday: DateTime.saturday,
      );
      expect(progress[0].spentAmount, const Money.minor(25000));
      expect(progress[1].spentAmount, const Money.minor(7000));
      expect(progress[1].window.lastDay, DateTime(2026, 12, 3));
    });
  });

  group('storage', () {
    test('monthly records keep their old shape; new kinds round-trip', () {
      final monthly = BudgetModel.fromDomain(
        Budget(
          id: 'm',
          categoryId: 'food',
          amount: const Money.minor(1),
          period: _nov,
          createdAt: _created,
          updatedAt: _created,
        ),
      ).toJson();
      expect(monthly.keys, isNot(contains('cadence')));
      expect(monthly.keys, isNot(contains('startDate')));
      expect(BudgetModel.fromJson(monthly).cadence, BudgetCadence.monthly);

      for (final budget in [
        _weekly(),
        _custom(DateTime(2026, 11, 28), DateTime(2026, 12, 3)),
      ]) {
        final json = BudgetModel.fromDomain(budget).toJson();
        expect(BudgetModel.fromJson(json).toDomain(), budget);
      }
    });

    test('rejects incomplete or inverted ranges and unknown kinds', () {
      final json = BudgetModel.fromDomain(
        _custom(DateTime(2026, 11, 28), DateTime(2026, 12, 3)),
      ).toJson();
      for (final bad in [
        {...json}..remove('endDate'),
        {...json, 'endDate': '2026-11-01'},
        {...json, 'cadence': 'daily'},
        {...json, 'cadence': 'weekly'}..remove('startDate'),
      ]) {
        expect(() => BudgetModel.fromJson(bad), throwsFormatException);
      }
    });
  });

  group('SaveBudget', () {
    late InMemoryBudgetLocalDataSource budgets;
    late InMemoryCategoryLocalDataSource categories;
    late BudgetRepositoryImpl repository;
    late SaveBudget save;
    var ids = 0;

    setUp(() async {
      budgets = InMemoryBudgetLocalDataSource();
      categories = InMemoryCategoryLocalDataSource();
      repository = BudgetRepositoryImpl(localDataSource: budgets);
      final categoryRepository = CategoryRepositoryImpl(
        localDataSource: categories,
      );
      await categoryRepository.saveCategories(const [
        Category(
          id: 'food',
          type: TransactionType.expense,
          name: 'Food',
          localizationKey: null,
          iconKey: 'restaurant',
          colorValue: 0,
          sortOrder: 0,
        ),
      ]);
      save = SaveBudget(
        budgetRepository: repository,
        categoryRepository: categoryRepository,
        generateId: () => 'b${ids++}',
        now: () => _created,
        firstWeekday: () => DateTime.saturday,
      );
    });

    tearDown(() async {
      await budgets.close();
      await categories.close();
    });

    SaveBudgetInput input(
      BudgetCadence cadence, {
      DateTime? start,
      DateTime? end,
    }) => SaveBudgetInput(
      categoryId: 'food',
      amount: const Money.minor(10000),
      period: _nov,
      cadence: cadence,
      startDate: start,
      endDate: end,
    );

    test('weekly starts on the week start; one per category', () async {
      await save(input(BudgetCadence.weekly, start: DateTime(2026, 11, 18)));
      final saved = (await repository.getBudgets()).single;
      expect(saved.startDate, DateTime(2026, 11, 14));
      expect(saved.period, _nov);
      await expectLater(
        save(input(BudgetCadence.weekly, start: DateTime(2026, 12))),
        throwsA(isA<DuplicateBudgetException>()),
      );
      // A monthly limit for the same category is a different budget.
      await save(input(BudgetCadence.monthly));
      expect(await repository.getBudgets(period: _nov), hasLength(2));
    });

    test('custom ranges must be valid and must not overlap', () async {
      await save(
        input(
          BudgetCadence.custom,
          start: DateTime(2026, 11, 28),
          end: DateTime(2026, 12, 3),
        ),
      );
      await expectLater(
        save(
          input(
            BudgetCadence.custom,
            start: DateTime(2026, 12, 3),
            end: DateTime(2026, 12, 10),
          ),
        ),
        throwsA(isA<DuplicateBudgetException>()),
      );
      await save(
        input(
          BudgetCadence.custom,
          start: DateTime(2026, 12, 4),
          end: DateTime(2026, 12, 10),
        ),
      );
      for (final (from, to) in [
        (DateTime(2026, 12, 10), DateTime(2026, 12, 4)),
        (DateTime(2026), DateTime(2027, 6)),
        (null, DateTime(2026, 12, 4)),
      ]) {
        await expectLater(
          save(input(BudgetCadence.custom, start: from, end: to)),
          throwsA(isA<InvalidBudgetException>()),
        );
      }
      expect(
        await repository.getBudgets(
          period: const BudgetPeriod(year: 2026, month: 12),
        ),
        hasLength(2),
      );
    });
  });
}
