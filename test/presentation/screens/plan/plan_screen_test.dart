import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/theme/app_theme.dart';
import 'package:masrofy/data/datasources/categories/category_local_data_source.dart';
import 'package:masrofy/data/datasources/record_store/hive_record_store.dart';
import 'package:masrofy/data/repositories/category_repository_impl.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/debt.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/recurring_payment.dart';
import 'package:masrofy/domain/entities/savings_goal.dart';
import 'package:masrofy/domain/usecases/debts/debt_service.dart';
import 'package:masrofy/domain/usecases/goals/goal_service.dart';
import 'package:masrofy/domain/usecases/recurring/recurring_service.dart';
import 'package:masrofy/domain/usecases/transactions/save_transaction.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/cubits/plan/bills_cubit.dart';
import 'package:masrofy/presentation/cubits/plan/debts_cubit.dart';
import 'package:masrofy/presentation/cubits/plan/goals_cubit.dart';
import 'package:masrofy/presentation/screens/plan/bills_tab.dart';
import 'package:masrofy/presentation/screens/plan/debts_tab.dart';
import 'package:masrofy/presentation/screens/plan/goals_tab.dart';

import '../../../support/accounts_test_support.dart';

class _NoopSaveTransaction implements SaveTransaction {
  @override
  Future<void> call(SaveTransactionInput input) async {}
}

void main() {
  late InMemoryRecordStore<Debt> debts;
  late InMemoryRecordStore<SavingsGoal> goals;
  late InMemoryRecordStore<Account> accounts;
  var ids = 0;

  setUp(() {
    debts = InMemoryRecordStore<Debt>((d) => d.id);
    goals = InMemoryRecordStore<SavingsGoal>((g) => g.id);
    accounts = InMemoryRecordStore<Account>((a) => a.id, englishTestAccounts);
  });

  Future<void> pump(WidgetTester tester, Widget tab) async {
    final debtsCubit = DebtsCubit(
      debts: debts,
      service: DebtService(
        debts: debts,
        accounts: accounts,
        generateId: () => 'id-${ids++}',
      ),
    )..load();
    final goalsCubit = GoalsCubit(
      goals: goals,
      service: GoalService(
        goals: goals,
        accounts: accounts,
        generateId: () => 'id-${ids++}',
      ),
    )..load();
    final rules = InMemoryRecordStore<RecurringPayment>((r) => r.id);
    final billsCubit = BillsCubit(
      rules: rules,
      watchTransactions: () =>
          Stream<List<FinancialTransaction>>.value(const []),
      service: RecurringService(
        rules: rules,
        accounts: accounts,
        categories: CategoryRepositoryImpl(
          localDataSource: InMemoryCategoryLocalDataSource(),
        ),
        saveTransaction: _NoopSaveTransaction(),
        generateId: () => 'id-${ids++}',
      ),
    )..load();
    addTearDown(debtsCubit.close);
    addTearDown(goalsCubit.close);
    addTearDown(billsCubit.close);
    await tester.pumpWidget(
      withTestAccounts(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: debtsCubit),
            BlocProvider.value(value: goalsCubit),
            BlocProvider.value(value: billsCubit),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light(),
            home: Scaffold(body: tab),
          ),
        ),
        cubit: testAccountsCubit(accounts: englishTestAccounts),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('records a loan and a partial repayment', (tester) async {
    await pump(tester, const DebtsTab());
    expect(find.text('No debts'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('debts-add-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('debt-person-field')),
      'Mona',
    );
    await tester.enterText(
      find.byKey(const ValueKey('debt-amount-field')),
      '1,500',
    );
    await tester.tap(find.byKey(const ValueKey('debt-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Mona'), findsOneWidget);
    expect(find.textContaining('1,500'), findsWidgets);
    final debt = (await debts.getAll()).single;
    expect(debt.direction, DebtDirection.owedToMe);
    expect(debt.entries.single.accountId, isNull);

    await tester.tap(find.text('Mona'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('debt-repay-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('debt-entry-amount-field')),
      '2000',
    );
    await tester.tap(find.byKey(const ValueKey('debt-entry-save-button')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('More than what is left'),
      findsOneWidget,
      reason: 'repayments larger than the remaining amount are refused',
    );

    await tester.enterText(
      find.byKey(const ValueKey('debt-entry-amount-field')),
      '500',
    );
    await tester.tap(find.byKey(const ValueKey('debt-entry-save-button')));
    await tester.pumpAndSettle();
    expect((await debts.getAll()).single.remaining.minorUnits, 100000);
  });

  testWidgets('creates a goal and contributes to it', (tester) async {
    await pump(tester, const GoalsTab());

    await tester.tap(find.byKey(const ValueKey('goals-add-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('goal-name-field')),
      'Laptop',
    );
    await tester.enterText(
      find.byKey(const ValueKey('goal-target-field')),
      '20000',
    );
    await tester.tap(find.byKey(const ValueKey('goal-save-button')));
    await tester.pumpAndSettle();
    expect(find.text('Laptop'), findsOneWidget);
    expect(find.textContaining('virtual'), findsOneWidget);

    await tester.tap(find.text('Laptop'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('goal-contribute-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('goal-entry-amount-field')),
      '5000',
    );
    await tester.tap(find.byKey(const ValueKey('goal-entry-save-button')));
    await tester.pumpAndSettle();

    expect((await goals.getAll()).single.progress, 0.25);
  });

  testWidgets('bills tab explains that reminders record nothing', (
    tester,
  ) async {
    await pump(tester, const BillsTab());
    expect(find.text('No bills yet'), findsOneWidget);
    expect(find.byKey(const ValueKey('bills-add-button')), findsOneWidget);
  });

  testWidgets('a debt due today is due, not overdue', (tester) async {
    final now = DateTime.now();
    await debts.save(
      Debt(
        id: 'd',
        personName: 'Omar',
        direction: DebtDirection.iOwe,
        dueDate: DateTime(now.year, now.month, now.day),
        entries: [
          DebtEntry(
            id: 'e',
            kind: DebtEntryKind.principal,
            amount: Money.fromMajor(50),
            date: now,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      ),
    );
    await pump(tester, const DebtsTab());
    expect(find.text('Omar'), findsOneWidget);
    expect(find.textContaining('Overdue'), findsNothing);

    // Settling it in full is celebrated, not just "saved".
    await tester.tap(find.text('Omar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('debt-repay-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('debt-entry-save-button')));
    await tester.pumpAndSettle();
    expect(find.text('Debt with Omar is fully settled'), findsOneWidget);
  });

  testWidgets('a refused entry deletion explains itself inside the sheet', (
    tester,
  ) async {
    final now = DateTime(2026, 12);
    DebtEntry entry(String id, DebtEntryKind kind) => DebtEntry(
      id: id,
      kind: kind,
      amount: Money.fromMajor(50),
      date: now,
    );
    await debts.save(
      Debt(
        id: 'd',
        personName: 'Omar',
        direction: DebtDirection.iOwe,
        entries: [
          entry('loan', DebtEntryKind.principal),
          entry('paid', DebtEntryKind.repayment),
        ],
        createdAt: now,
        updatedAt: now,
      ),
    );
    await pump(tester, const DebtsTab());
    await tester.tap(find.text('Omar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('debt-entry-delete-loan')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('inline-error')), findsOneWidget);
    expect((await debts.getAll()).single.entries, hasLength(2));
  });
}
