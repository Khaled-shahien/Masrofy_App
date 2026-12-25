import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/di/service_locator.dart';
import 'package:masrofy/presentation/widgets/transactions/add_transaction_sheet.dart';

import '../../../support/app_harness.dart';

/// Typed text must not be lost by a stray tap (or Back) outside a form.
void main() {
  setUp(setUpInMemoryApp);
  tearDown(serviceLocator.reset);

  final amount = find.byKey(const ValueKey('transaction_amount_field'));
  final line = find.byKey(const ValueKey('quick-entry-field'));
  final close = find.byKey(const ValueKey('sheet-close-button'));
  final keep = find.byKey(const ValueKey('keep-editing-button'));
  final discard = find.byKey(const ValueKey('discard-entry-button'));
  final sheet = find.byType(AddTransactionSheet);

  Future<void> openSheet(WidgetTester tester) async {
    await pumpInMemoryApp(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(sheet, findsOne);
  }

  Future<void> tapOutside(WidgetTester tester) async {
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
  }

  testWidgets('an untouched form closes at once', (tester) async {
    await openSheet(tester);
    await tapOutside(tester);
    expect(sheet, findsNothing);
  });

  testWidgets('a tap outside keeps what was typed', (tester) async {
    await openSheet(tester);
    await tester.enterText(amount, '45');
    await tester.pump();

    await tapOutside(tester);
    expect(find.text('Close without saving?'), findsOne);
    await tester.tap(keep);
    await tester.pumpAndSettle();
    expect(sheet, findsOne);
    expect(tester.widget<TextFormField>(amount).controller!.text, '45');

    await tester.tap(close);
    await tester.pumpAndSettle();
    await tester.tap(discard);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
  });

  testWidgets('Back asks after a typed line', (tester) async {
    await openSheet(tester);
    await tester.enterText(line, 'coffee 45');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(keep, findsOne);
    expect(sheet, findsOne);
  });

  testWidgets('a drag does not close a form', (tester) async {
    await openSheet(tester);
    await tester.enterText(amount, '45');
    await tester.pump();
    await tester.fling(
      find.text('Add transaction').last,
      const Offset(0, 600),
      2000,
    );
    await tester.pumpAndSettle();
    expect(sheet, findsOne);
  });

  testWidgets('saving does not ask', (tester) async {
    await openSheet(tester);
    await tester.enterText(amount, '45');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('save_transaction_button')));
    await tester.pumpAndSettle();
    expect(keep, findsNothing);
    expect(sheet, findsNothing);
  });
}
