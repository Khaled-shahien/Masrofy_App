import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:masrofy/di/service_locator.dart';
import 'package:masrofy/domain/repositories/transaction_repository.dart';
import 'package:masrofy/presentation/screens/review/month_review_screen.dart';
import 'package:masrofy/presentation/widgets/charts/balance_history_card.dart';
import 'package:masrofy/routing/app_routes.dart';

import '../../../support/app_harness.dart';

void main() {
  final now = DateTime.now();
  final lastMonth = DateTime(now.year, now.month - 1);

  setUp(() async {
    await setUpInMemoryApp();
    await serviceLocator<TransactionRepository>().saveTransactions([
      for (var day = 1; day <= 5; day++)
        testExpense(
          't$day',
          day * 100,
          DateTime(lastMonth.year, lastMonth.month, day, 12),
          note: 'Purchase $day',
        ),
      testExpense(
        'before',
        900,
        DateTime(lastMonth.year, lastMonth.month - 1, 9, 12),
      ),
    ]);
  });
  tearDown(serviceLocator.reset);

  Future<void> open(WidgetTester tester) async {
    await pumpInMemoryApp(tester);
    GoRouter.of(
      tester.element(find.byType(NavigationBar)),
    ).go(AppRoutes.reports);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('month-review-tile')));
    await tester.pumpAndSettle();
    expect(find.byType(MonthReviewScreen), findsOneWidget);
  }

  testWidgets('Reports leads to the recap of the last finished month', (
    tester,
  ) async {
    await open(tester);
    expect(find.textContaining('1,500'), findsWidgets);
    expect(find.textContaining('more than the month before'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('review-biggest-expense')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('transaction-details-sheet')),
      findsOneWidget,
    );
    expect(find.text('Purchase 5'), findsWidgets);
  });

  testWidgets('moves between finished months only', (tester) async {
    await open(tester);
    IconButton button(String key) =>
        tester.widget<IconButton>(find.byKey(ValueKey(key)));
    expect(button('review-next-month').onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('review-previous-month')));
    await tester.pumpAndSettle();
    // One entry is too little for a recap, and there is nothing earlier.
    expect(find.text('No review for this month'), findsOneWidget);
    expect(button('review-previous-month').onPressed, isNull);
    expect(button('review-next-month').onPressed, isNotNull);
  });

  testWidgets('Accounts shows the money over time', (tester) async {
    await pumpInMemoryApp(tester);
    GoRouter.of(
      tester.element(find.byType(NavigationBar)),
    ).go(AppRoutes.accounts);
    await tester.pumpAndSettle();

    // The entries of this test belong to no account.
    expect(find.byType(BalanceHistoryCard), findsNothing);

    final repository = serviceLocator<TransactionRepository>();
    await repository.saveTransactions([
      for (final transaction in await repository.getTransactions())
        transaction.copyWith(accountId: 'acc_cash'),
    ]);
    await tester.pumpAndSettle();
    expect(find.byType(BalanceHistoryCard), findsOneWidget);
    expect(find.textContaining('since'), findsOneWidget);
  });
}
