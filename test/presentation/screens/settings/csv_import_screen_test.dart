import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:masrofy/data/catalog/default_category_catalog.dart';
import 'package:masrofy/data/datasources/categories/category_local_data_source.dart';
import 'package:masrofy/data/datasources/transactions/transaction_local_data_source.dart';
import 'package:masrofy/data/import/csv_file_picker.dart';
import 'package:masrofy/data/import/csv_import_service.dart';
import 'package:masrofy/data/models/category_model.dart';
import 'package:masrofy/data/repositories/category_repository_impl.dart';
import 'package:masrofy/data/repositories/transaction_repository_impl.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/cubits/import/csv_import_cubit.dart';
import 'package:masrofy/presentation/screens/settings/csv_import_screen.dart';

import '../../../support/accounts_test_support.dart';

PickedCsvFile _file(String csv) => PickedCsvFile(
  name: 'bank.csv',
  bytes: Uint8List.fromList(utf8.encode(csv)),
);

void main() {
  late TransactionRepositoryImpl transactions;
  late InMemoryCsvFilePicker picker;

  setUp(() {
    transactions = TransactionRepositoryImpl(
      localDataSource: InMemoryTransactionLocalDataSource(),
    );
    picker = InMemoryCsvFilePicker();
  });

  Future<void> open(WidgetTester tester) async {
    final service = CsvImportService(
      picker: picker,
      transactions: transactions,
      categories: CategoryRepositoryImpl(
        localDataSource: InMemoryCategoryLocalDataSource(
          defaultCategories.map(CategoryModel.fromDomain),
        ),
      ),
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/import'),
              child: const Text('open'),
            ),
          ),
        ),
        GoRoute(
          path: '/import',
          builder: (_, _) => BlocProvider(
            create: (_) => CsvImportCubit(service: service),
            child: const CsvImportScreen(),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      withTestAccounts(
        MaterialApp.router(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('maps, previews and imports only ready rows', (tester) async {
    picker.nextFile = _file(
      'Date,Description,Debit,Credit\n'
      '2026-11-01,ATM,500.00,\n'
      '2026-11-02,Salary,,9000.00\n'
      '2026-11-03,???,oops,\n',
    );
    await open(tester);

    expect(find.text('bank.csv'), findsOneWidget);
    expect(find.text('Import 2'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Can’t read: 1'), 200);
    expect(find.text('Ready: 2'), findsOneWidget);
    expect(
      find.text('Amount not understood', skipOffstage: false),
      findsWidgets,
    );

    await tester.tap(find.byKey(const ValueKey('csv-import-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('csv-import-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Imported 2 transactions'), findsOneWidget);
    expect(find.text('open'), findsOneWidget); // back on the previous page
    final saved = await transactions.getTransactions();
    expect(saved, hasLength(2));
    final atm = saved.singleWhere((t) => t.note == 'ATM');
    expect(atm.type, TransactionType.expense);
    expect(atm.amount, const Money.minor(50000));
    expect(atm.accountId, LegacyAccountIds.cash);
  });

  testWidgets('a second import of the same file adds nothing', (tester) async {
    const csv = 'Date,Amount\n01/11/2026,-45\n';
    picker.nextFile = _file(csv);
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('csv-import-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('csv-import-confirm')));
    await tester.pumpAndSettle();

    picker.nextFile = _file(csv);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Already saved: 1'), 200);
    final button = tester.widget<ButtonStyleButton>(
      find.byKey(const ValueKey('csv-import-button')),
    );
    expect(button.onPressed, isNull);
    expect(await transactions.getTransactions(), hasLength(1));
  });

  testWidgets('cancelling the picker leaves the screen', (tester) async {
    await open(tester);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('an unreadable file offers another pick', (tester) async {
    picker.nextFile = PickedCsvFile(
      name: 'x.csv',
      bytes: Uint8List.fromList([0xFF, 0xFE, 0x00]),
    );
    await open(tester);
    expect(find.byKey(const ValueKey('csv-import-pick-again')), findsOneWidget);
    expect(await transactions.getTransactions(), isEmpty);
  });
}
