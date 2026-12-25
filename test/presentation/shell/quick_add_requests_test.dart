import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/di/service_locator.dart';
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
}
