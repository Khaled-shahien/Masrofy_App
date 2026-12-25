import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/di/service_locator.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/repositories/transaction_repository.dart';
import 'package:masrofy/presentation/quick_add/quick_add_requests.dart';
import 'package:masrofy/presentation/widgets/transactions/add_transaction_sheet.dart';

import '../../support/app_harness.dart';

void main() {
  setUp(setUpInMemoryApp);
  tearDown(serviceLocator.reset);

  testWidgets('a request opens the add sheet once, however often it is made', (
    tester,
  ) async {
    await pumpInMemoryApp(tester);
    expect(find.byType(AddTransactionSheet), findsNothing);

    final requests = serviceLocator<QuickAddRequests>()..request();
    await tester.pumpAndSettle();
    requests.request();
    await tester.pumpAndSettle();
    expect(find.byType(AddTransactionSheet), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AddTransactionSheet), findsNothing);
  });

  testWidgets('a request made before the app was on screen waits for it', (
    tester,
  ) async {
    serviceLocator<QuickAddRequests>().request(TransactionEntryMode.income);
    await pumpInMemoryApp(tester);

    expect(
      tester
          .widget<AddTransactionSheet>(find.byType(AddTransactionSheet))
          .initialMode,
      TransactionEntryMode.income,
    );
  });

  testWidgets('only entries of the chosen type are offered to repeat', (
    tester,
  ) async {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await serviceLocator<TransactionRepository>().saveTransactions([
      for (final id in ['a', 'b']) testExpense(id, 90, yesterday, note: 'Uber'),
      for (final id in ['c', 'd'])
        testExpense(id, 14000, yesterday, note: 'Salary').copyWith(
          type: TransactionType.income,
          categoryId: 'income_salary',
        ),
    ]);
    serviceLocator<QuickAddRequests>().request(TransactionEntryMode.income);
    await pumpInMemoryApp(tester);
    final sheet = find.byType(AddTransactionSheet);
    Finder offered(String note) =>
        find.descendant(of: sheet, matching: find.textContaining('$note ·'));
    expect(offered('Salary'), findsOneWidget);
    expect(offered('Uber'), findsNothing);

    await tester.tap(
      find.descendant(of: sheet, matching: find.text('Expense')),
    );
    await tester.pumpAndSettle();
    expect(offered('Salary'), findsNothing);
    expect(offered('Uber'), findsOneWidget);
  });
}
