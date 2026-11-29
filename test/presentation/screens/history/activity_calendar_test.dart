import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' as intl;
import 'package:masrofy/core/theme/app_theme.dart';
import 'package:masrofy/data/datasources/categories/category_local_data_source.dart';
import 'package:masrofy/data/datasources/record_store/hive_record_store.dart';
import 'package:masrofy/data/repositories/category_repository_impl.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/recurring_payment.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/recurring/recurring_service.dart';
import 'package:masrofy/domain/usecases/transactions/save_transaction.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/cubits/plan/bills_cubit.dart';
import 'package:masrofy/presentation/screens/history/activity_calendar.dart';

import '../../../support/accounts_test_support.dart';

class _NoopSaveTransaction implements SaveTransaction {
  @override
  Future<void> call(SaveTransactionInput input) async {}
}

final _now = DateTime(2026, 11, 15, 10);

FinancialTransaction _tx(String id, DateTime date, int minor, String note) =>
    FinancialTransaction(
      id: id,
      type: TransactionType.expense,
      amount: Money.minor(minor),
      categoryId: 'food',
      date: date,
      note: note,
      createdAt: date,
      updatedAt: date,
    );

void main() {
  Future<List<FinancialTransaction>> pump(
    WidgetTester tester, {
    List<FinancialTransaction> transactions = const [],
    List<RecurringPayment> bills = const [],
    double textScale = 1,
    String locale = 'en',
  }) async {
    final tapped = <FinancialTransaction>[];
    final rules = InMemoryRecordStore<RecurringPayment>((r) => r.id, bills);
    final accounts = InMemoryRecordStore<Account>(
      (a) => a.id,
      englishTestAccounts,
    );
    final billsCubit = BillsCubit(
      rules: rules,
      watchTransactions: () => Stream.value(transactions),
      now: () => _now,
      service: RecurringService(
        rules: rules,
        accounts: accounts,
        categories: CategoryRepositoryImpl(
          localDataSource: InMemoryCategoryLocalDataSource(),
        ),
        saveTransaction: _NoopSaveTransaction(),
        generateId: () => 'id',
      ),
    )..load();
    addTearDown(billsCubit.close);
    await tester.pumpWidget(
      withTestAccounts(
        BlocProvider.value(
          value: billsCubit,
          child: MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ActivityCalendar(
                  transactions: transactions,
                  categoriesById: const {},
                  onTransactionTap: tapped.add,
                  now: () => _now,
                ),
              ),
            ),
          ),
        ),
        cubit: testAccountsCubit(accounts: englishTestAccounts),
      ),
    );
    await tester.pumpAndSettle();
    return tapped;
  }

  testWidgets('shows month totals, day details and bill dues', (tester) async {
    final tapped = await pump(
      tester,
      transactions: [
        _tx('a', DateTime(2026, 11, 3, 9), 12050, 'Koshary'),
        _tx('b', DateTime(2026, 11, 15, 9), 4000, 'Metro'),
      ],
      bills: [
        RecurringPayment(
          id: 'net',
          title: 'Internet',
          type: TransactionType.expense,
          amount: const Money.minor(45000),
          categoryId: 'food',
          frequency: RecurrenceFrequency.monthly,
          startDate: DateTime(2026, 10, 20),
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
      ],
    );

    expect(find.text('November 2026'), findsOneWidget);
    // Today is selected first.
    expect(find.textContaining('Metro'), findsOneWidget);
    expect(find.textContaining('Koshary'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('calendar-day-2026-11-3')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Koshary'), findsOneWidget);
    await tester.tap(find.textContaining('Koshary'));
    expect(tapped.single.id, 'a');

    await tester.tap(find.byKey(const ValueKey('calendar-day-2026-11-20')));
    await tester.pumpAndSettle();
    expect(find.text('Internet'), findsOneWidget);
    expect(find.text('Due'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('calendar-previous-month')));
    await tester.pumpAndSettle();
    expect(find.text('October 2026'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('calendar-day-2026-10-20')));
    await tester.pumpAndSettle();
    expect(find.text('Overdue'), findsOneWidget);
  });

  testWidgets('day cells describe themselves to screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      transactions: [_tx('a', DateTime(2026, 11, 3, 9), 12050, 'Koshary')],
    );
    final node = tester.getSemantics(
      find.byKey(const ValueKey('calendar-day-2026-11-3')),
    );
    expect(node.label, contains('November 3'));
    expect(node.label, contains('spent'));
    expect(node.flagsCollection.isButton, isTrue);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('fits at 200 % text in Arabic', (tester) async {
    await pump(
      tester,
      transactions: [_tx('a', DateTime(2026, 11, 3, 9), 12050, 'كشري')],
      textScale: 2,
      locale: 'ar',
    );
    expect(tester.takeException(), isNull);
    expect(
      find.text(intl.DateFormat.yMMMM('ar').format(DateTime(2026, 11))),
      findsOneWidget,
    );
  });
}
