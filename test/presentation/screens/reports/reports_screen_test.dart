import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/settings/app_settings_store.dart';
import 'package:masrofy/core/theme/app_theme.dart';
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
import 'package:masrofy/domain/usecases/reports/build_report.dart';
import 'package:masrofy/domain/usecases/transactions/delete_transaction.dart';
import 'package:masrofy/domain/usecases/transactions/restore_transaction.dart';
import 'package:masrofy/domain/usecases/transactions/save_transaction.dart';
import 'package:masrofy/domain/usecases/transactions/watch_transactions.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/cubits/reports/reports_cubit.dart';
import 'package:masrofy/presentation/cubits/reports/reports_state.dart';
import 'package:masrofy/presentation/cubits/settings/app_settings_cubit.dart';
import 'package:masrofy/presentation/cubits/transactions/transactions_cubit.dart';
import 'package:masrofy/presentation/screens/reports/reports_screen.dart';
import 'package:masrofy/presentation/widgets/layout/hero_card.dart';
import '../../../support/accounts_test_support.dart';

void main() {
  testWidgets('renders report metrics, charts, and filters', (tester) async {
    final harness = _ReportHarness(hasTransactions: true);
    addTearDown(harness.close);
    final loaded = harness.cubit.stream.firstWhere(
      (state) => state.status == ReportsStatus.loaded,
    );
    harness.cubit.load();
    await loaded;

    await _pumpScreen(tester, harness);

    // The hero card: spent, received and what is left of it.
    final hero = find.byType(HeroCard);
    expect(hero, findsOneWidget);
    for (final amount in ['250', '900', '650']) {
      expect(
        find.descendant(of: hero, matching: find.textContaining(amount)),
        findsOneWidget,
        reason: amount,
      );
    }
    expect(find.text('Filters'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Expense distribution'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Expense distribution'), findsOneWidget);
    expect(find.text('Trend over time'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('report-category-food')),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Food'), findsWidgets);
  });

  testWidgets('renders empty report state for selected filters', (
    tester,
  ) async {
    final harness = _ReportHarness(hasTransactions: false);
    addTearDown(harness.close);
    final empty = harness.cubit.stream.firstWhere(
      (state) => state.status == ReportsStatus.empty,
    );
    harness.cubit.load();
    await empty;

    await _pumpScreen(tester, harness);

    expect(find.text('No report data'), findsOneWidget);
    expect(find.textContaining('Record one expense'), findsOneWidget);
  });

  testWidgets('hidden amounts stay hidden in every figure and chart', (
    tester,
  ) async {
    final harness = _ReportHarness(hasTransactions: true);
    addTearDown(harness.close);
    final store = InMemoryAppSettingsStore();
    await store.saveHideFinancialAmounts(true);
    final settings = AppSettingsCubit(store: store);
    addTearDown(settings.close);
    harness.cubit.load();
    await tester.pumpAndSettle();
    tester.view
      ..physicalSize = const Size(500, 4000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pumpScreen(tester, harness, settings: settings);

    expect(find.byKey(const ValueKey('report-category-food')), findsOneWidget);
    expect(find.textContaining('••••'), findsWidgets);
    expect(find.textContaining('250'), findsNothing);
    expect(find.textContaining('900'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('250|900')), findsNothing);
  });

  testWidgets('clearing filters resets the dropdowns on screen', (
    tester,
  ) async {
    final harness = _ReportHarness(hasTransactions: true);
    addTearDown(harness.close);
    harness.cubit.load();
    await tester.pumpAndSettle();
    await _pumpScreen(tester, harness);

    // An account that no longer exists used to crash the dropdown.
    harness.cubit
      ..setCategory('food')
      ..setAccount('deleted-account');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // What is filtered by is written on the page itself.
    final active = find.widgetWithText(Chip, 'Food');
    expect(active, findsOneWidget);
    final openFilters = find.byKey(const ValueKey('reports-filters-button'));
    final category = find.byKey(const ValueKey('reports-category-filter'));
    await tester.tap(openFilters);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.descendant(of: category, matching: find.text('Food')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('reports-filters-done')));
    await tester.pumpAndSettle();

    final clear = find.byKey(const ValueKey('reports-clear-filters'));
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(active, findsNothing);
    expect(clear, findsNothing);
    await tester.tap(openFilters);
    await tester.pumpAndSettle();
    expect(category, findsOneWidget);
    expect(
      find.descendant(of: category, matching: find.text('Food')),
      findsNothing,
    );
  });
}

Future<void> _pumpScreen(
  WidgetTester tester,
  _ReportHarness harness, {
  AppSettingsCubit? settings,
}) async {
  await tester.pumpWidget(
    withTestAccounts(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: harness.cubit),
          BlocProvider.value(value: harness.transactions),
          if (settings != null) BlocProvider.value(value: settings),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light(),
          home: const Scaffold(body: ReportsScreen()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _ReportHarness {
  _ReportHarness({required bool hasTransactions}) {
    categoryDataSource = InMemoryCategoryLocalDataSource([
      CategoryModel.fromDomain(_category('food', TransactionType.expense)),
      CategoryModel.fromDomain(_category('salary', TransactionType.income)),
    ]);
    transactionDataSource = InMemoryTransactionLocalDataSource([
      if (hasTransactions) ...[
        FinancialTransactionModel.fromDomain(
          _transaction(
            id: 'expense',
            type: TransactionType.expense,
            amount: Money.fromMajor(250),
            categoryId: 'food',
            accountId: LegacyAccountIds.cash,
          ),
        ),
        FinancialTransactionModel.fromDomain(
          _transaction(
            id: 'income',
            type: TransactionType.income,
            amount: Money.fromMajor(900),
            categoryId: 'salary',
            accountId: LegacyAccountIds.instaPay,
          ),
        ),
      ],
    ]);
    final categoryRepository = CategoryRepositoryImpl(
      localDataSource: categoryDataSource,
    );
    final transactionRepository = TransactionRepositoryImpl(
      localDataSource: transactionDataSource,
    );
    cubit = ReportsCubit(
      watchTransactions: WatchTransactions(transactionRepository),
      watchCategories: WatchCategories(categoryRepository),
      buildReport: BuildReport(now: () => DateTime(2026, 7, 15)),
    );
    transactions = TransactionsCubit(
      watchTransactions: WatchTransactions(transactionRepository),
      watchCategories: WatchCategories(categoryRepository),
      saveTransaction: SaveTransaction(
        repository: transactionRepository,
        categoryRepository: categoryRepository,
      ),
      deleteTransaction: DeleteTransaction(transactionRepository),
      restoreTransaction: RestoreTransaction(transactionRepository),
    );
  }

  late final InMemoryCategoryLocalDataSource categoryDataSource;
  late final InMemoryTransactionLocalDataSource transactionDataSource;
  late final ReportsCubit cubit;
  late final TransactionsCubit transactions;

  Future<void> close() async {
    await cubit.close();
    await transactions.close();
    await categoryDataSource.close();
    await transactionDataSource.close();
  }
}

Category _category(String id, TransactionType type) {
  return Category(
    id: id,
    type: type,
    name: id == 'food' ? 'Food' : 'Salary',
    localizationKey: null,
    iconKey: 'category',
    colorValue: 0xFF2A9D8F,
    sortOrder: 0,
  );
}

FinancialTransaction _transaction({
  required String id,
  required TransactionType type,
  required Money amount,
  required String categoryId,
  required String accountId,
}) {
  return FinancialTransaction(
    id: id,
    type: type,
    amount: amount,
    categoryId: categoryId,
    accountId: accountId,
    date: DateTime(2026, 7, 10),
    createdAt: DateTime(2026, 7, 10),
    updatedAt: DateTime(2026, 7, 10),
  );
}
