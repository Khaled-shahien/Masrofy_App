import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/security/secure_value_store.dart';
import 'package:masrofy/core/theme/app_theme.dart';
import 'package:masrofy/data/datasources/categories/category_local_data_source.dart';
import 'package:masrofy/data/datasources/transactions/transaction_local_data_source.dart';
import 'package:masrofy/data/models/category_model.dart';
import 'package:masrofy/data/models/financial_transaction_model.dart';
import 'package:masrofy/data/receipts/receipt_service.dart';
import 'package:masrofy/data/receipts/receipt_store.dart';
import 'package:masrofy/data/repositories/category_repository_impl.dart';
import 'package:masrofy/data/repositories/transaction_repository_impl.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/account_movement.dart';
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
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/cubits/transactions/transactions_cubit.dart';
import 'package:masrofy/presentation/cubits/transactions/transactions_state.dart';
import 'package:masrofy/presentation/screens/history/history_screen.dart';
import 'package:masrofy/presentation/widgets/transactions/show_add_transaction_sheet.dart';
import 'package:masrofy/presentation/widgets/transactions/transaction_list_tile.dart';

import '../../../support/accounts_test_support.dart';

void main() {
  testWidgets('filters history with debounced search', (tester) async {
    final harness = _HistoryHarness();
    addTearDown(harness.close);
    final ready = harness.cubit.stream.firstWhere(
      (state) =>
          state.status == TransactionsStatus.ready &&
          state.transactions.length == 2,
    );
    harness.cubit.load();
    await ready;

    await _pumpScreen(tester, harness.cubit);

    await tester.enterText(
      find.byKey(const ValueKey('transaction-search-field')),
      'salary',
    );
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('Food'), findsNothing);
  });

  testWidgets('opens details and edit transaction sheet', (tester) async {
    final harness = _HistoryHarness();
    addTearDown(harness.close);
    final ready = harness.cubit.stream.firstWhere(
      (state) =>
          state.status == TransactionsStatus.ready &&
          state.transactions.length == 2,
    );
    harness.cubit.load();
    await ready;

    await _pumpScreen(tester, harness.cubit);

    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Transaction details'), findsOneWidget);

    await tester.tap(find.text('Edit transaction'));
    await tester.pumpAndSettle();

    expect(find.text('Edit transaction'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('transaction_amount_field')),
      findsOneWidget,
    );
  });

  for (final refund in [false, true]) {
    testWidgets(
      refund ? 'records a refund of an expense' : 'duplicates a transaction',
      (tester) async {
        final harness = _HistoryHarness();
        addTearDown(harness.close);
        final ready = harness.cubit.stream.firstWhere(
          (state) =>
              state.status == TransactionsStatus.ready &&
              state.transactions.length == 2,
        );
        harness.cubit.load();
        await ready;
        await _pumpScreen(tester, harness.cubit);

        await tester.tap(find.text('Food'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(
            ValueKey(
              refund
                  ? 'transaction-refund-button'
                  : 'transaction-duplicate-button',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final refundSwitch = tester.widget<SwitchListTile>(
          find.byKey(const ValueKey('transaction-refund-switch')),
        );
        expect(refundSwitch.value, refund);
        await tester.ensureVisible(
          find.byKey(const ValueKey('save_transaction_button')),
        );
        await tester.tap(find.byKey(const ValueKey('save_transaction_button')));
        await tester.pumpAndSettle();

        final saved = await harness.transactionDataSource.getTransactions();
        expect(saved, hasLength(3));
        final copy = saved
            .map((m) => m.toDomain())
            .singleWhere((t) => t.id != 'food-1' && t.id != 'salary-1');
        final today = DateTime.now();
        expect(copy.categoryId, 'food');
        expect(copy.amount, Money.fromMajor(120));
        expect(copy.accountId, LegacyAccountIds.cash);
        expect(copy.isRefund, refund);
        expect(copy.date, DateTime(today.year, today.month, today.day));
      },
    );
  }

  testWidgets('attaches a receipt photo that a copy does not inherit', (
    tester,
  ) async {
    final harness = _HistoryHarness();
    addTearDown(harness.close);
    final ready = harness.cubit.stream.firstWhere(
      (state) =>
          state.status == TransactionsStatus.ready &&
          state.transactions.length == 2,
    );
    harness.cubit.load();
    await ready;
    final store = EncryptedReceiptStore(
      files: InMemoryReceiptFiles(),
      keys: InMemorySecureValueStore(),
    );
    final receipts = ReceiptService(store: store, picker: _PngPicker());
    await _pumpScreen(tester, harness.cubit, receipts: receipts);

    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit transaction'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('receipt-add-button')),
    );
    await tester.tap(find.byKey(const ValueKey('receipt-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('receipt-source-gallery')));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('receipt-remove-button')), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('save_transaction_button')),
    );
    await tester.tap(find.byKey(const ValueKey('save_transaction_button')));
    await tester.pumpAndSettle();

    final edited = (await harness.transactionDataSource.getTransactions())
        .singleWhere((m) => m.id == 'food-1');
    expect(edited.receiptId, isNotNull);
    expect(await store.read(edited.receiptId!), isNotNull);

    // The details sheet shows the photo; a duplicate starts without it.
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('receipt-thumbnail')), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('transaction-duplicate-button')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('receipt-add-button')), findsOneWidget);
  });

  testWidgets('splits a purchase, shows its parts, deletes them together', (
    tester,
  ) async {
    final harness = _HistoryHarness();
    addTearDown(harness.close);
    final ready = harness.cubit.stream.firstWhere(
      (state) =>
          state.status == TransactionsStatus.ready &&
          state.transactions.length == 2,
    );
    harness.cubit.load();
    await ready;
    await _pumpScreen(tester, harness.cubit);

    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit transaction'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('transaction-split-switch')),
    );
    await tester.tap(find.byKey(const ValueKey('transaction-split-switch')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('transaction-refund-switch')),
      findsNothing,
    );

    // Part 1 starts as Food 120; make it 70 and give 50 to Home goods.
    await tester.ensureVisible(find.byKey(const ValueKey('split-amount-0')));
    await tester.enterText(find.byKey(const ValueKey('split-amount-0')), '70');
    await tester.pumpAndSettle();
    expect(find.textContaining('Left to assign'), findsOneWidget);
    // The untouched second row is not flagged before the user reaches it.
    expect(find.text('Choose a category'), findsNothing);
    expect(find.text('Enter a valid amount'), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('split-category-1')));
    await tester.tap(find.byKey(const ValueKey('split-category-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home goods').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('split-amount-1')), '50');
    await tester.pumpAndSettle();
    expect(find.text('The parts add up to the total'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('save_transaction_button')),
    );
    await tester.tap(find.byKey(const ValueKey('save_transaction_button')));
    await tester.pumpAndSettle();

    final saved = (await harness.transactionDataSource.getTransactions())
        .map((m) => m.toDomain())
        .toList();
    expect(saved.map((t) => t.id), isNot(contains('food-1')));
    final parts = saved.where((t) => t.isSplit).toList();
    expect(parts, hasLength(2));
    expect(
      Money.sum(parts.map((t) => t.amount)),
      Money.fromMajor(120),
    );

    // The purchase is one row with its total; its details show the parts.
    expect(find.text('Home goods'), findsNothing);
    final row = find.ancestor(
      of: find.text('Food · Home goods'),
      matching: find.byType(TransactionListTile),
    );
    expect(
      find.descendant(of: row, matching: find.textContaining('120')),
      findsOneWidget,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('split-details')), findsOneWidget);
    expect(find.text('Split into 2 categories'), findsOneWidget);
    await tester.tap(find.text('Delete transaction').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(
      (await harness.transactionDataSource.getTransactions()).map((m) => m.id),
      ['salary-1'],
    );
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await harness.transactionDataSource.getTransactions(), hasLength(3));
  });

  testWidgets('a bill payment cannot be split, so the bill stays paid', (
    tester,
  ) async {
    // Splitting replaced the payment's deterministic ID (rec_<bill>_<date>)
    // with split part IDs, so the bill showed as unpaid again.
    final harness = _HistoryHarness(foodRecurringId: 'bill-1');
    addTearDown(harness.close);
    final ready = harness.cubit.stream.firstWhere(
      (state) =>
          state.status == TransactionsStatus.ready &&
          state.transactions.length == 2,
    );
    harness.cubit.load();
    await ready;
    await _pumpScreen(tester, harness.cubit);

    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit transaction'));
    await tester.pumpAndSettle();

    final splitSwitch = tester.widget<SwitchListTile>(
      find.byKey(const ValueKey('transaction-split-switch')),
    );
    expect(splitSwitch.onChanged, isNull);
    expect(find.textContaining('bill payment can’t be split'), findsOneWidget);
  });

  testWidgets('keeps what is typed in the amount filter and sums the result', (
    tester,
  ) async {
    final harness = _HistoryHarness();
    addTearDown(harness.close);
    final ready = harness.cubit.stream.firstWhere(
      (state) =>
          state.status == TransactionsStatus.ready &&
          state.transactions.length == 2,
    );
    harness.cubit.load();
    await ready;
    await _pumpScreen(tester, harness.cubit);
    expect(find.byKey(const ValueKey('filter-result-summary')), findsNothing);

    final minAmount = find.byKey(
      const ValueKey('transaction-min-amount-field'),
    );
    await tester.tap(find.byKey(const ValueKey('history-filters-button')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(minAmount);
    // Parsing "12." and writing it back used to eat the decimal point.
    await tester.enterText(minAmount, '12.');
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: minAmount,
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      '12.',
    );
    expect(harness.cubit.state.filter.minAmount, Money.fromMajor(12));
    final show = find.byKey(const ValueKey('filters-show-button'));
    await tester.ensureVisible(show);
    await tester.tap(show);
    await tester.pumpAndSettle();
    expect(minAmount, findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('filter-result-summary')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('filter-result-summary')), findsOneWidget);
  });

  testWidgets('a failed save keeps the form and says why inside it', (
    tester,
  ) async {
    final harness = _HistoryHarness();
    addTearDown(harness.close);
    harness.cubit.load();
    await tester.pumpAndSettle();
    await _pumpScreen(tester, harness.cubit);
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit transaction'));
    await tester.pumpAndSettle();
    final amount = find.byKey(const ValueKey('transaction_amount_field'));
    await tester.enterText(amount, '77');

    harness.transactionDataSource.failWrites = true;
    final save = find.byKey(const ValueKey('save_transaction_button'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    // A snackbar would have been hidden behind the sheet.
    expect(find.byKey(const ValueKey('inline-error')), findsOneWidget);
    expect(find.text('77'), findsOneWidget);

    harness.transactionDataSource.failWrites = false;
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(amount, findsNothing);
  });

  testWidgets('view names stay on one line on a narrow phone', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final harness = _HistoryHarness();
    addTearDown(harness.close);
    final ready = harness.cubit.stream.firstWhere(
      (state) => state.status == TransactionsStatus.ready,
    );
    harness.cubit.load();
    await ready;
    final date = DateTime(2026, 7, 12);
    await _pumpScreen(
      tester,
      harness.cubit,
      movements: [
        AccountMovement(
          id: 'move',
          kind: MovementKind.transfer,
          amount: Money.fromMajor(50),
          fromAccountId: LegacyAccountIds.cash,
          toAccountId: LegacyAccountIds.instaPay,
          date: date,
          createdAt: date,
          updatedAt: date,
        ),
      ],
    );

    for (final name in ['Transactions', 'Calendar', 'Transfers']) {
      final label = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(const ValueKey('activity-kind-toggle')),
          matching: find.text(name),
        ),
      );
      final lines = label.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: name.length),
      );
      expect(lines, hasLength(1), reason: '"$name" broke across lines');
    }
  });

  testWidgets('one written line fills the whole form', (tester) async {
    final harness = _HistoryHarness();
    addTearDown(harness.close);
    harness.cubit.load();
    await tester.pumpAndSettle();
    await _pumpScreen(tester, harness.cubit);
    showAddTransactionSheet(
      tester.element(find.byType(HistoryScreen)),
    ).ignore();
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('quick-entry-field')),
      'home goods 45.5 إنستاباي yesterday',
    );
    await tester.pumpAndSettle();
    expect(find.text('45.5'), findsOneWidget);
    // The keyboard covers the rest of the form, so the line itself says what
    // it understood.
    final understood = tester
        .widget<TextField>(find.byKey(const ValueKey('quick-entry-field')))
        .decoration!
        .helperText!;
    for (final part in ['45.50', 'Home goods', 'إنستاباي', 'Yesterday']) {
      expect(understood, contains(part));
    }

    await tester.tap(find.byKey(const ValueKey('save_transaction_button')));
    await tester.pumpAndSettle();

    final saved = harness.cubit.state.transactions.singleWhere(
      (t) => !['food-1', 'salary-1'].contains(t.id),
    );
    expect(saved.type, TransactionType.expense);
    expect(saved.amount, Money.tryParse('45.5'));
    expect(saved.categoryId, 'home');
    expect(saved.accountId, LegacyAccountIds.instaPay);
    final yesterday = DateUtils.dateOnly(
      DateTime.now(),
    ).subtract(const Duration(hours: 1));
    expect(DateUtils.isSameDay(saved.date, yesterday), isTrue);
  });

  testWidgets('a line without an amount asks for one', (tester) async {
    final harness = _HistoryHarness();
    addTearDown(harness.close);
    harness.cubit.load();
    await tester.pumpAndSettle();
    await _pumpScreen(tester, harness.cubit);
    showAddTransactionSheet(
      tester.element(find.byType(HistoryScreen)),
    ).ignore();
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('quick-entry-field')),
      'home goods',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save_transaction_button')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('transaction_amount_field')),
      findsOneWidget,
    );
    expect(harness.cubit.state.transactions, hasLength(2));
  });

  testWidgets('a new transaction offers the categories used most', (
    tester,
  ) async {
    final harness = _HistoryHarness();
    addTearDown(harness.close);
    // A short category list needs no shortcuts.
    for (final id in ['clothes', 'health', 'gifts']) {
      await harness.categoryDataSource.saveCategory(
        CategoryModel.fromDomain(_category(id, id, TransactionType.expense)),
      );
    }
    for (final (days, category) in [(0, 'home'), (1, 'home'), (2, 'gifts')]) {
      await harness.cubit.save(
        SaveTransactionInput(
          type: TransactionType.expense,
          amount: Money.fromMajor(5),
          categoryId: category,
          date: DateTime.now().subtract(Duration(days: days)),
        ),
      );
    }
    harness.cubit.load();
    await tester.pumpAndSettle();
    await _pumpScreen(tester, harness.cubit);
    showAddTransactionSheet(
      tester.element(find.byType(HistoryScreen)),
    ).ignore();
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('transaction_amount_field')),
      '9',
    );
    // Most used first; the unused ones follow in their usual order.
    double x(String id) =>
        tester.getTopLeft(find.byKey(ValueKey('category-tile-$id'))).dx;
    expect(x('home'), lessThan(x('gifts')));
    for (final unused in ['clothes', 'health', 'food']) {
      expect(x('gifts'), lessThan(x(unused)));
    }
    await tester.tap(find.byKey(const ValueKey('category-tile-home')));
    await tester.pumpAndSettle();
    final save = find.byKey(const ValueKey('save_transaction_button'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    final saved = await harness.transactionDataSource.getTransactions();
    expect(
      saved.where(
        (t) =>
            t.categoryId == 'home' && t.toDomain().amount == Money.fromMajor(9),
      ),
      hasLength(1),
    );
  });
}

/// A valid 1×1 PNG.
class _PngPicker implements ReceiptPicker {
  @override
  Future<Uint8List?> pick(ReceiptSource source) async => base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgYPj/HwADAgH/'
    'eLeZ8wAAAABJRU5ErkJggg==',
  );
}

Future<void> _pumpScreen(
  WidgetTester tester,
  TransactionsCubit cubit, {
  ReceiptService? receipts,
  List<AccountMovement> movements = const [],
}) async {
  final app = BlocProvider.value(
    value: cubit,
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(),
      home: const Scaffold(body: HistoryScreen()),
    ),
  );
  await tester.pumpWidget(
    withTestAccounts(
      receipts == null
          ? app
          : RepositoryProvider.value(value: receipts, child: app),
      cubit: testAccountsCubit(movements: movements),
    ),
  );
  await tester.pumpAndSettle();
}

class _HistoryHarness {
  _HistoryHarness({String? foodRecurringId}) {
    categoryDataSource = InMemoryCategoryLocalDataSource([
      CategoryModel.fromDomain(
        _category('food', 'Food', TransactionType.expense),
      ),
      CategoryModel.fromDomain(
        _category('salary', 'Salary', TransactionType.income),
      ),
      CategoryModel.fromDomain(
        _category('home', 'Home goods', TransactionType.expense),
      ),
    ]);
    transactionDataSource = _FlakyTransactions([
      FinancialTransactionModel.fromDomain(
        _transaction(
          id: 'food-1',
          type: TransactionType.expense,
          categoryId: 'food',
          note: 'Groceries',
          accountId: LegacyAccountIds.cash,
          recurringId: foodRecurringId,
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
        now: () => DateTime(2026, 7, 12),
      ),
      deleteTransaction: DeleteTransaction(transactionRepository),
      restoreTransaction: RestoreTransaction(transactionRepository),
      saveSplit: SaveSplitTransaction(
        repository: transactionRepository,
        categoryRepository: categoryRepository,
        generateId: () => 'g1',
      ),
    );
  }

  late final InMemoryCategoryLocalDataSource categoryDataSource;
  late final _FlakyTransactions transactionDataSource;
  late final TransactionsCubit cubit;

  Future<void> close() async {
    await cubit.close();
    await categoryDataSource.close();
    await transactionDataSource.close();
  }
}

Category _category(String id, String name, TransactionType type) {
  return Category(
    id: id,
    type: type,
    name: name,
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
  String? recurringId,
}) {
  return FinancialTransaction(
    id: id,
    type: type,
    amount: Money.fromMajor(type == TransactionType.expense ? 120 : 1000),
    categoryId: categoryId,
    accountId: accountId,
    note: note,
    recurringId: recurringId,
    date: DateTime(2026, 7, 10),
    createdAt: DateTime(2026, 7, 10),
    updatedAt: DateTime(2026, 7, 10),
  );
}

class _FlakyTransactions extends InMemoryTransactionLocalDataSource {
  _FlakyTransactions(super.transactions);

  bool failWrites = false;

  @override
  Future<void> saveTransaction(FinancialTransactionModel transaction) =>
      failWrites
      ? throw StateError('disk full')
      : super.saveTransaction(transaction);
}
