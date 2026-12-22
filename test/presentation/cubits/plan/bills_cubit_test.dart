import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/datasources/categories/category_local_data_source.dart';
import 'package:masrofy/data/datasources/record_store/hive_record_store.dart';
import 'package:masrofy/data/datasources/transactions/transaction_local_data_source.dart';
import 'package:masrofy/data/models/category_model.dart';
import 'package:masrofy/data/repositories/category_repository_impl.dart';
import 'package:masrofy/data/repositories/transaction_repository_impl.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/category.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/recurring_payment.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/plan/plan_validation.dart';
import 'package:masrofy/domain/usecases/recurring/recurring_service.dart';
import 'package:masrofy/domain/usecases/transactions/save_transaction.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/cubits/plan/bills_cubit.dart';
import 'package:masrofy/presentation/cubits/plan/plan_failure.dart';

final _now = DateTime(2026, 11, 29, 12);

void main() {
  group('BillsCubit', () {
    late InMemoryRecordStore<RecurringPayment> rules;
    late TransactionRepositoryImpl transactions;
    late CategoryRepositoryImpl categories;
    late BillsCubit cubit;
    var ids = 0;

    setUp(() {
      ids = 0;
      rules = InMemoryRecordStore<RecurringPayment>((r) => r.id);
      transactions = TransactionRepositoryImpl(
        localDataSource: InMemoryTransactionLocalDataSource(),
      );
      categories = CategoryRepositoryImpl(
        localDataSource: InMemoryCategoryLocalDataSource([
          CategoryModel.fromDomain(
            const Category(
              id: 'internet',
              type: TransactionType.expense,
              name: 'Internet',
              localizationKey: null,
              iconKey: 'wifi',
              colorValue: 0,
              sortOrder: 0,
            ),
          ),
        ]),
      );
      final accounts = InMemoryRecordStore<Account>((a) => a.id, [
        Account(
          id: 'bank',
          name: 'bank',
          kind: AccountKind.bank,
          openingBalance: Money.zero,
          colorValue: 0,
          iconKey: 'bank',
          createdAt: _now,
          updatedAt: _now,
        ),
      ]);
      cubit = BillsCubit(
        rules: rules,
        watchTransactions: transactions.watchTransactions,
        service: RecurringService(
          rules: rules,
          accounts: accounts,
          categories: categories,
          saveTransaction: SaveTransaction(
            repository: transactions,
            categoryRepository: categories,
            accounts: accounts,
            now: () => _now,
          ),
          generateId: () => 'bill-${ids++}',
          now: () => _now,
        ),
        now: () => _now,
      );
    });

    tearDown(() => cubit.close());

    Future<bool> saveInternet({int pounds = 250, int interval = 1}) =>
        cubit.save(
          title: 'Internet',
          type: TransactionType.expense,
          amount: Money.fromMajor(pounds),
          categoryId: 'internet',
          frequency: RecurrenceFrequency.monthly,
          startDate: DateTime(2026, 11, 20),
          interval: interval,
          accountId: 'bank',
        );

    Future<BillsState> next(bool Function(BillsState) test) =>
        cubit.stream.firstWhere(test);

    test('loading again recovers from a failed load', () async {
      var broken = true;
      final flaky = BillsCubit(
        rules: rules,
        watchTransactions: () => broken
            ? Stream.error(StateError('unreadable'))
            : Stream.value(const []),
        service: RecurringService(
          rules: rules,
          accounts: InMemoryRecordStore<Account>((a) => a.id),
          categories: categories,
          saveTransaction: SaveTransaction(
            repository: transactions,
            categoryRepository: categories,
          ),
          generateId: () => 'unused',
        ),
        now: () => _now,
      );
      addTearDown(flaky.close);
      flaky.load();
      await flaky.stream.firstWhere((s) => s.status == PlanStatus.failure);

      broken = false;
      final ready = flaky.stream.firstWhere(
        (s) => s.status == PlanStatus.ready,
      );
      flaky.load();
      await ready;
      expect(flaky.state.failure, isNull);
    });

    test('loads, pays, skips, pauses, deletes and restores bills', () async {
      final ready = next((s) => s.status == PlanStatus.ready);
      cubit
        ..load()
        ..load(); // A second load does not subscribe twice.
      await ready;
      expect(cubit.state.bills, isEmpty);

      final added = next((s) => s.bills.length == 1);
      expect(await saveInternet(), isTrue);
      await added;
      final bill = cubit.state.bills.single;
      expect(bill.status, BillStatus.overdue);
      expect(cubit.state.upcoming, [bill]);
      expect(cubit.state.inactive, isEmpty);

      final paid = next((s) => s.bills.single.paidCount == 1);
      expect(
        await cubit.markPaid(
          ruleId: bill.rule.id,
          dueDate: DateTime(2026, 11, 20),
          amount: Money.fromMajor(260),
          paidOn: _now,
          accountId: 'bank',
        ),
        isTrue,
      );
      await paid;
      expect(cubit.state.bills.single.nextDue, DateTime(2026, 12, 20));

      final skipped = next(
        (s) => s.bills.single.nextDue == DateTime(2027, 1, 20),
      );
      expect(await cubit.skip(bill.rule.id, DateTime(2026, 12, 20)), isTrue);
      await skipped;

      final paused = next((s) => s.bills.single.status == BillStatus.paused);
      expect(await cubit.setPaused(bill.rule.id, paused: true), isTrue);
      await paused;
      expect(cubit.state.active, isEmpty);
      expect(cubit.state.inactive, hasLength(1));

      final gone = next((s) => s.bills.isEmpty);
      final removed = await cubit.delete(bill.rule.id);
      await gone;
      expect(removed?.id, bill.rule.id);

      final back = next((s) => s.bills.length == 1);
      await cubit.restore(removed!);
      await back;
    });

    test('reports typed failures from the service', () async {
      expect(await saveInternet(pounds: 0), isFalse);
      expect(cubit.state.failure, PlanFailure.invalidAmount);
      expect(await saveInternet(interval: 13), isFalse);
      expect(cubit.state.failure, PlanFailure.invalidSchedule);
      expect(await cubit.skip('missing', _now), isFalse);
      expect(cubit.state.failure, PlanFailure.save);
      expect(await cubit.delete('missing'), isNull);
    });

    test('a broken stream is a load failure', () async {
      final broken = BillsCubit(
        rules: rules,
        watchTransactions: () =>
            Stream<List<FinancialTransaction>>.error(StateError('corrupt')),
        service: RecurringService(
          rules: rules,
          accounts: InMemoryRecordStore<Account>((a) => a.id),
          categories: CategoryRepositoryImpl(
            localDataSource: InMemoryCategoryLocalDataSource(),
          ),
          saveTransaction: SaveTransaction(
            repository: transactions,
            categoryRepository: CategoryRepositoryImpl(
              localDataSource: InMemoryCategoryLocalDataSource(),
            ),
          ),
          generateId: () => 'x',
        ),
      );
      addTearDown(broken.close);
      final failed = broken.stream.firstWhere(
        (s) => s.status == PlanStatus.failure,
      );
      broken.load();
      expect((await failed).failure, PlanFailure.load);
    });
  });

  group('runPlanAction', () {
    Future<PlanFailure?> failureOf(Object error) async {
      PlanFailure? reported;
      final result = await runPlanAction<int>(
        'test',
        () => Future<int>.error(error),
        (failure) => reported = failure,
      );
      expect(result, isNull);
      return reported;
    }

    test('maps every plan reason to a failure', () async {
      const expected = {
        PlanFailureReason.invalidName: PlanFailure.invalidName,
        PlanFailureReason.invalidAmount: PlanFailure.invalidAmount,
        PlanFailureReason.amountTooHigh: PlanFailure.amountTooHigh,
        PlanFailureReason.entryHasRepayments: PlanFailure.entryHasRepayments,
        PlanFailureReason.unknownAccount: PlanFailure.unknownAccount,
        PlanFailureReason.archivedAccount: PlanFailure.archivedAccount,
        PlanFailureReason.unknownCategory: PlanFailure.unknownCategory,
        PlanFailureReason.invalidSchedule: PlanFailure.invalidSchedule,
        PlanFailureReason.notFound: PlanFailure.save,
      };
      expect(expected.keys, containsAll(PlanFailureReason.values));
      for (final MapEntry(:key, :value) in expected.entries) {
        expect(await failureOf(PlanValidationException(key)), value);
      }
    });

    test('maps transaction validation and unexpected errors', () async {
      Future<PlanFailure?> of(TransactionValidationFailureReason reason) =>
          failureOf(TransactionValidationException(reason, ''));
      expect(
        await of(TransactionValidationFailureReason.invalidAmount),
        PlanFailure.invalidAmount,
      );
      expect(
        await of(TransactionValidationFailureReason.unknownAccount),
        PlanFailure.unknownAccount,
      );
      expect(
        await of(TransactionValidationFailureReason.categoryTypeMismatch),
        PlanFailure.unknownCategory,
      );
      expect(await failureOf(StateError('disk')), PlanFailure.save);
    });

    test('returns the result when the action succeeds', () async {
      final result = await runPlanAction<int>(
        'test',
        () async => 7,
        (_) => fail('no failure expected'),
      );
      expect(result, 7);
    });

    test('every failure has localized text in both languages', () {
      for (final code in ['ar', 'en']) {
        final l10n = lookupAppLocalizations(Locale(code));
        for (final failure in PlanFailure.values) {
          expect(localizedPlanFailure(l10n, failure), isNotEmpty);
        }
      }
    });
  });
}
