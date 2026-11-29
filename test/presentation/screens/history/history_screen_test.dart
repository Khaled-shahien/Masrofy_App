import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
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
import 'package:masrofy/domain/entities/category.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/categories/watch_categories.dart';
import 'package:masrofy/domain/usecases/transactions/delete_transaction.dart';
import 'package:masrofy/domain/usecases/transactions/restore_transaction.dart';
import 'package:masrofy/domain/usecases/transactions/save_transaction.dart';
import 'package:masrofy/domain/usecases/transactions/watch_transactions.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/cubits/transactions/transactions_cubit.dart';
import 'package:masrofy/presentation/cubits/transactions/transactions_state.dart';
import 'package:masrofy/presentation/screens/history/history_screen.dart';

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
    expect(find.text('Transaction details'), findsOneWidget);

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
    ),
  );
  await tester.pumpAndSettle();
}

class _HistoryHarness {
  _HistoryHarness() {
    categoryDataSource = InMemoryCategoryLocalDataSource([
      CategoryModel.fromDomain(
        _category('food', 'Food', TransactionType.expense),
      ),
      CategoryModel.fromDomain(
        _category('salary', 'Salary', TransactionType.income),
      ),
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
        now: () => DateTime(2026, 7, 12),
      ),
      deleteTransaction: DeleteTransaction(transactionRepository),
      restoreTransaction: RestoreTransaction(transactionRepository),
    );
  }

  late final InMemoryCategoryLocalDataSource categoryDataSource;
  late final InMemoryTransactionLocalDataSource transactionDataSource;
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
