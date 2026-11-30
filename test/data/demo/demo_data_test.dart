import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/catalog/default_category_catalog.dart';
import 'package:masrofy/data/datasources/budgets/budget_local_data_source.dart';
import 'package:masrofy/data/datasources/record_store/hive_record_store.dart';
import 'package:masrofy/data/datasources/transactions/transaction_local_data_source.dart';
import 'package:masrofy/data/demo/demo_data.dart';
import 'package:masrofy/data/repositories/budget_repository_impl.dart';
import 'package:masrofy/data/repositories/transaction_repository_impl.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/account_movement.dart';
import 'package:masrofy/domain/entities/debt.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/recurring_payment.dart';
import 'package:masrofy/domain/entities/savings_goal.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/accounts/account_balances.dart';
import 'package:masrofy/domain/usecases/insights/spending_insights.dart';
import 'package:masrofy/domain/usecases/recurring/recurrence_schedule.dart';
import 'package:masrofy/domain/value_objects/money.dart';

import '../../support/accounts_test_support.dart';

void main() {
  final now = DateTime(2026, 11, 18, 10);

  group('sample set', () {
    final data = buildDemoData(now: now, localeCode: 'ar');

    test('every record is marked as sample data', () {
      final ids = [
        ...data.accounts.map((a) => a.id),
        ...data.transactions.map((t) => t.id),
        ...data.movements.map((m) => m.id),
        ...data.budgets.map((b) => b.id),
        ...data.recurring.map((r) => r.id),
        ...data.goals.map((g) => g.id),
        ...data.debts.map((d) => d.id),
      ];
      expect(ids.every(isDemoId), isTrue);
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('references point to real categories and sample accounts', () {
      final categories = {for (final c in defaultCategories) c.id: c};
      final accounts = {for (final a in data.accounts) a.id};
      for (final t in data.transactions) {
        expect(categories[t.categoryId]?.type, t.type, reason: t.id);
        expect(accounts, contains(t.accountId));
        expect(t.date.isAfter(now), isFalse, reason: 'no future spending');
      }
      for (final b in data.budgets) {
        expect(categories, contains(b.categoryId));
      }
      expect(accounts, contains(data.recurring.single.accountId));
    });

    test('balances stay positive and Home has insights to show', () {
      final overview = buildAccountsOverview(
        accounts: data.accounts,
        transactions: data.transactions,
        movements: data.movements,
        debts: data.debts,
      );
      for (final balance in overview.active) {
        expect(balance.balance.isNegative, isFalse, reason: balance.account.id);
      }
      expect(
        buildSpendingInsights(transactions: data.transactions, now: now),
        isNotEmpty,
      );
    });

    test('names follow the app language', () {
      final english = buildDemoData(now: now, localeCode: 'en');
      expect(english.goals.single.name, 'Summer trip');
      expect(data.goals.single.name, 'مصيف الصيف');
    });
  });

  group('service', () {
    late TransactionRepositoryImpl transactions;
    late BudgetRepositoryImpl budgets;
    late InMemoryRecordStore<Account> accounts;
    late InMemoryRecordStore<AccountMovement> movements;
    late InMemoryRecordStore<RecurringPayment> recurring;
    late InMemoryRecordStore<SavingsGoal> goals;
    late InMemoryRecordStore<Debt> debts;
    late DemoDataService service;

    setUp(() {
      transactions = TransactionRepositoryImpl(
        localDataSource: InMemoryTransactionLocalDataSource(),
      );
      budgets = BudgetRepositoryImpl(
        localDataSource: InMemoryBudgetLocalDataSource(),
      );
      accounts = InMemoryRecordStore<Account>((a) => a.id, legacyTestAccounts);
      movements = InMemoryRecordStore<AccountMovement>((m) => m.id);
      recurring = InMemoryRecordStore<RecurringPayment>((r) => r.id);
      goals = InMemoryRecordStore<SavingsGoal>((g) => g.id);
      debts = InMemoryRecordStore<Debt>((d) => d.id);
      service = DemoDataService(
        transactions: transactions,
        budgets: budgets,
        accounts: accounts,
        movements: movements,
        recurring: recurring,
        goals: goals,
        debts: debts,
        localeCode: () => 'en',
        now: () => now,
      );
    });

    FinancialTransaction own(String id, {String? accountId}) =>
        FinancialTransaction(
          id: id,
          type: TransactionType.expense,
          amount: const Money.minor(5000),
          categoryId: 'expense_food_drink',
          date: now,
          accountId: accountId,
          createdAt: now,
          updatedAt: now,
        );

    test('offered only before the user records anything', () async {
      expect(await service.canLoad(), isTrue);
      await transactions.saveTransaction(own('mine'));
      expect(await service.canLoad(), isFalse);
    });

    test('remove takes away exactly the sample records', () async {
      await service.load();
      expect(await transactions.getTransactions(), isNotEmpty);
      expect(await goals.getAll(), hasLength(1));

      // The user tries the app: pays the sample bill and adds their own
      // expense on their own cash account.
      final bill = (await recurring.getAll()).single;
      final due = RecurrenceSchedule.nextOpenOccurrence(
        bill,
        isPaid: (_) => false,
      )!;
      await transactions.saveTransaction(
        own(
          RecurrenceSchedule.transactionIdFor(bill.id, due),
        ).copyWith(recurringId: bill.id),
      );
      await transactions.saveTransaction(
        own('mine', accountId: LegacyAccountIds.cash),
      );

      expect(await service.remove(), 0);
      expect((await transactions.getTransactions()).map((t) => t.id), [
        'mine',
      ]);
      expect(await budgets.getBudgets(includeArchived: true), isEmpty);
      for (final store in [movements, recurring, goals, debts]) {
        expect(await store.getAll(), isEmpty);
      }
      expect(
        (await accounts.getAll()).map((a) => a.id),
        legacyTestAccounts.map((a) => a.id),
      );
    });

    test('a sample account the user used is kept', () async {
      await service.load();
      await transactions.saveTransaction(
        own('mine', accountId: '${demoIdPrefix}acc_wallet'),
      );
      expect(await service.remove(), 1);
      expect(
        (await accounts.getAll()).where((a) => isDemoId(a.id)).single.id,
        '${demoIdPrefix}acc_wallet',
      );
      expect((await transactions.getTransactions()).single.id, 'mine');
    });
  });
}
