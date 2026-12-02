import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/datasources/categories/category_local_data_source.dart';
import 'package:masrofy/data/datasources/record_store/hive_record_store.dart';
import 'package:masrofy/data/datasources/transactions/transaction_local_data_source.dart';
import 'package:masrofy/data/models/category_model.dart';
import 'package:masrofy/data/repositories/category_repository_impl.dart';
import 'package:masrofy/data/repositories/transaction_repository_impl.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/category.dart';
import 'package:masrofy/domain/entities/debt.dart';
import 'package:masrofy/domain/entities/recurring_payment.dart';
import 'package:masrofy/domain/entities/savings_goal.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/accounts/account_balances.dart';
import 'package:masrofy/domain/usecases/debts/debt_service.dart';
import 'package:masrofy/domain/usecases/goals/goal_service.dart';
import 'package:masrofy/domain/usecases/plan/plan_validation.dart';
import 'package:masrofy/domain/usecases/recurring/recurring_service.dart';
import 'package:masrofy/domain/usecases/transactions/save_transaction.dart';
import 'package:masrofy/domain/value_objects/money.dart';

final _now = DateTime(2026, 11, 29, 12);

Account _account(String id, {bool archived = false}) => Account(
  id: id,
  name: id,
  kind: AccountKind.cash,
  openingBalance: Money.fromMajor(1000),
  colorValue: 0,
  iconKey: 'payments',
  isArchived: archived,
  createdAt: _now,
  updatedAt: _now,
);

Matcher _reason(PlanFailureReason reason) => throwsA(
  isA<PlanValidationException>().having((e) => e.reason, 'reason', reason),
);

void main() {
  var ids = 0;
  String nextId() => 'id-${ids++}';
  setUp(() => ids = 0);

  group('DebtService', () {
    late InMemoryRecordStore<Debt> debts;
    late InMemoryRecordStore<Account> accounts;
    late DebtService service;

    setUp(() {
      debts = InMemoryRecordStore<Debt>((d) => d.id);
      accounts = InMemoryRecordStore<Account>((a) => a.id, [
        _account('cash'),
        _account('old', archived: true),
      ]);
      service = DebtService(
        debts: debts,
        accounts: accounts,
        generateId: nextId,
        now: () => _now,
      );
    });

    test('lending moves money out of the account without an expense', () async {
      final debt = await service.createDebt(
        personName: ' Mona ',
        direction: DebtDirection.owedToMe,
        amount: Money.fromMajor(300),
        date: _now,
        accountId: 'cash',
      );
      expect(debt.personName, 'Mona');
      expect(debt.remaining, Money.fromMajor(300));

      await service.addEntry(
        debtId: debt.id,
        kind: DebtEntryKind.repayment,
        amount: Money.fromMajor(100),
        date: _now,
        accountId: 'cash',
      );

      final overview = buildAccountsOverview(
        accounts: await accounts.getAll(),
        transactions: const [],
        debts: await debts.getAll(),
      );
      // 1000 - 300 lent + 100 repaid; no transactions were created.
      expect(overview.byId('cash')!.balance, Money.fromMajor(800));
      expect((await debts.getAll()).single.remaining, Money.fromMajor(200));
    });

    test('borrowing adds money and repaying it removes it', () async {
      final debt = await service.createDebt(
        personName: 'Uncle',
        direction: DebtDirection.iOwe,
        amount: Money.fromMajor(500),
        date: _now,
        accountId: 'cash',
      );
      await service.addEntry(
        debtId: debt.id,
        kind: DebtEntryKind.repayment,
        amount: Money.fromMajor(500),
        date: _now,
        accountId: 'cash',
      );

      final stored = (await debts.getAll()).single;
      expect(stored.isSettled, isTrue);
      final overview = buildAccountsOverview(
        accounts: await accounts.getAll(),
        transactions: const [],
        debts: [stored],
      );
      expect(overview.byId('cash')!.balance, Money.fromMajor(1000));
    });

    test('rejects over-repayment, blank names and archived accounts', () async {
      final debt = await service.createDebt(
        personName: 'Ali',
        direction: DebtDirection.owedToMe,
        amount: Money.fromMajor(50),
        date: _now,
      );
      await expectLater(
        service.addEntry(
          debtId: debt.id,
          kind: DebtEntryKind.repayment,
          amount: Money.fromMajor(51),
          date: _now,
        ),
        _reason(PlanFailureReason.amountTooHigh),
      );
      await expectLater(
        service.createDebt(
          personName: '  ',
          direction: DebtDirection.owedToMe,
          amount: Money.fromMajor(1),
          date: _now,
        ),
        _reason(PlanFailureReason.invalidName),
      );
      await expectLater(
        service.createDebt(
          personName: 'x',
          direction: DebtDirection.owedToMe,
          amount: Money.fromMajor(1),
          date: _now,
          accountId: 'old',
        ),
        _reason(PlanFailureReason.archivedAccount),
      );
    });

    test('deleting the last entry deletes the debt', () async {
      final debt = await service.createDebt(
        personName: 'Ali',
        direction: DebtDirection.owedToMe,
        amount: Money.fromMajor(50),
        date: _now,
      );
      await service.deleteEntry(
        debtId: debt.id,
        entryId: debt.entries.single.id,
      );
      expect(await debts.getAll(), isEmpty);
    });

    test('a principal entry backing repayments cannot be deleted', () async {
      final debt = await service.createDebt(
        personName: 'Ali',
        direction: DebtDirection.owedToMe,
        amount: Money.fromMajor(100),
        date: _now,
        accountId: 'cash',
      );
      await service.addEntry(
        debtId: debt.id,
        kind: DebtEntryKind.principal,
        amount: Money.fromMajor(50),
        date: _now,
        accountId: 'cash',
      );
      await service.addEntry(
        debtId: debt.id,
        kind: DebtEntryKind.repayment,
        amount: Money.fromMajor(120),
        date: _now,
        accountId: 'cash',
      );
      final current = (await debts.getAll()).single;
      final added = current.entries[1];

      // 150 owed, 120 repaid: removing the 50 would leave 120 repaid of 100.
      await expectLater(
        service.deleteEntry(debtId: debt.id, entryId: added.id),
        _reason(PlanFailureReason.entryHasRepayments),
      );
      expect((await debts.getAll()).single.entries, hasLength(3));

      // Once the repayment is gone, the extra principal can go too.
      await service.deleteEntry(
        debtId: debt.id,
        entryId: current.entries[2].id,
      );
      await service.deleteEntry(debtId: debt.id, entryId: added.id);
      final left = (await debts.getAll()).single;
      expect(left.principal, Money.fromMajor(100));
      expect(left.repaid, Money.zero);
    });

    test('a repayment entry can always be deleted', () async {
      final debt = await service.createDebt(
        personName: 'Ali',
        direction: DebtDirection.iOwe,
        amount: Money.fromMajor(100),
        date: _now,
      );
      await service.addEntry(
        debtId: debt.id,
        kind: DebtEntryKind.repayment,
        amount: Money.fromMajor(100),
        date: _now,
      );
      final repayment = (await debts.getAll()).single.entries.last;
      await service.deleteEntry(debtId: debt.id, entryId: repayment.id);
      expect((await debts.getAll()).single.remaining, Money.fromMajor(100));
    });
  });

  group('GoalService', () {
    late InMemoryRecordStore<SavingsGoal> goals;
    late GoalService service;

    setUp(() {
      goals = InMemoryRecordStore<SavingsGoal>((g) => g.id);
      service = GoalService(
        goals: goals,
        accounts: InMemoryRecordStore<Account>((a) => a.id, [_account('cash')]),
        generateId: nextId,
        now: () => _now,
      );
    });

    test('tracks contributions, withdrawals and monthly need', () async {
      final goal = await service.saveGoal(
        name: 'Phone',
        target: Money.fromMajor(12000),
        iconKey: 'phone',
        colorValue: 0,
        deadline: DateTime(2027, 5),
        linkedAccountId: 'cash',
      );
      await service.addEntry(
        goalId: goal.id,
        amount: Money.fromMajor(3000),
        date: _now,
      );
      await service.addEntry(
        goalId: goal.id,
        amount: Money.fromMajor(-1000),
        date: _now,
      );

      final stored = (await goals.getAll()).single;
      expect(stored.saved, Money.fromMajor(2000));
      expect(stored.progress, closeTo(1 / 6, 1e-9));
      // 10,000 left over 6 months (Nov → May), rounded up to the piaster.
      expect(stored.monthlyNeeded(_now), const Money.minor(166667));
      await expectLater(
        service.addEntry(
          goalId: goal.id,
          amount: Money.fromMajor(-2001),
          date: _now,
        ),
        _reason(PlanFailureReason.amountTooHigh),
      );
    });

    test(
      'editing keeps history; unknown linked accounts are rejected',
      () async {
        final goal = await service.saveGoal(
          name: 'Trip',
          target: Money.fromMajor(100),
          iconKey: 'flight',
          colorValue: 0,
        );
        await service.addEntry(
          goalId: goal.id,
          amount: Money.fromMajor(100),
          date: _now,
        );
        await service.saveGoal(
          id: goal.id,
          name: 'Big trip',
          target: Money.fromMajor(200),
          iconKey: 'flight',
          colorValue: 0,
        );
        final stored = (await goals.getAll()).single;
        expect(stored.name, 'Big trip');
        expect(stored.entries, hasLength(1));
        expect(stored.isReached, isFalse);

        await expectLater(
          service.saveGoal(
            name: 'x',
            target: Money.fromMajor(1),
            iconKey: 'star',
            colorValue: 0,
            linkedAccountId: 'ghost',
          ),
          _reason(PlanFailureReason.unknownAccount),
        );
      },
    );
  });

  group('RecurringService', () {
    late InMemoryRecordStore<RecurringPayment> rules;
    late InMemoryTransactionLocalDataSource transactionSource;
    late RecurringService service;

    setUp(() {
      rules = InMemoryRecordStore<RecurringPayment>((r) => r.id);
      transactionSource = InMemoryTransactionLocalDataSource();
      final categories = CategoryRepositoryImpl(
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
      final accounts = InMemoryRecordStore<Account>(
        (a) => a.id,
        [_account('bank')],
      );
      service = RecurringService(
        rules: rules,
        accounts: accounts,
        categories: categories,
        saveTransaction: SaveTransaction(
          repository: TransactionRepositoryImpl(
            localDataSource: transactionSource,
          ),
          categoryRepository: categories,
          accounts: accounts,
          now: () => _now,
        ),
        generateId: nextId,
        now: () => _now,
      );
    });

    Future<RecurringPayment> internet() => service.saveRule(
      title: 'WE Internet',
      type: TransactionType.expense,
      amount: Money.fromMajor(250),
      categoryId: 'internet',
      frequency: RecurrenceFrequency.monthly,
      startDate: DateTime(2026, 11, 20),
      accountId: 'bank',
    );

    test('marking paid twice records exactly one transaction', () async {
      final rule = await internet();
      for (var i = 0; i < 2; i++) {
        await service.markPaid(
          ruleId: rule.id,
          dueDate: DateTime(2026, 11, 20),
          amount: Money.fromMajor(265),
          paidOn: _now,
          accountId: 'bank',
        );
      }

      final saved = await transactionSource.getTransactions();
      expect(saved, hasLength(1));
      expect(saved.single.id, 'rec_${rule.id}_20261120');
      expect(saved.single.recurringId, rule.id);
      expect(saved.single.amount, Money.fromMajor(265));
      expect(saved.single.type, TransactionType.expense);

      final views = buildBillViews(
        rules: await rules.getAll(),
        transactions: [for (final t in saved) t.toDomain()],
        now: _now,
      );
      expect(views.single.nextDue, DateTime(2026, 12, 20));
      expect(views.single.status, BillStatus.upcoming);
      expect(views.single.paidCount, 1);
    });

    test(
      'status covers overdue, due soon, skipped, paused and finished',
      () async {
        final rule = await internet();
        List<BillView> views() => buildBillViews(
          rules: [rule],
          transactions: const [],
          now: _now,
        );
        expect(views().single.status, BillStatus.overdue);
        expect(views().single.daysUntilDue, -9);

        await service.skip(ruleId: rule.id, dueDate: DateTime(2026, 11, 20));
        final skipped = (await rules.getAll()).single;
        final afterSkip = buildBillViews(
          rules: [skipped],
          transactions: const [],
          now: DateTime(2026, 12, 15),
        ).single;
        expect(afterSkip.nextDue, DateTime(2026, 12, 20));
        expect(afterSkip.status, BillStatus.dueSoon);

        await service.setPaused(rule.id, paused: true);
        expect(
          buildBillViews(
            rules: await rules.getAll(),
            transactions: const [],
            now: _now,
          ).single.status,
          BillStatus.paused,
        );

        final installment = rule.copyWith(occurrenceLimit: 1);
        final finished = buildBillViews(
          rules: [
            installment.copyWith(skippedDates: [DateTime(2026, 11, 20)]),
          ],
          transactions: const [],
          now: _now,
        ).single;
        expect(finished.status, BillStatus.finished);
        expect(finished.nextDue, isNull);
      },
    );

    test('rejects a category of the wrong type and bad schedules', () async {
      await expectLater(
        service.saveRule(
          title: 'Salary',
          type: TransactionType.income,
          amount: Money.fromMajor(1),
          categoryId: 'internet',
          frequency: RecurrenceFrequency.monthly,
          startDate: _now,
        ),
        _reason(PlanFailureReason.unknownCategory),
      );
      await expectLater(
        service.saveRule(
          title: 'Plan',
          type: TransactionType.expense,
          amount: Money.fromMajor(1),
          categoryId: 'internet',
          frequency: RecurrenceFrequency.monthly,
          startDate: _now,
          occurrenceLimit: 0,
        ),
        _reason(PlanFailureReason.invalidSchedule),
      );
    });
  });
}
