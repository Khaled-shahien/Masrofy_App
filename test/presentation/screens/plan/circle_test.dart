import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:masrofy/di/service_locator.dart';
import 'package:masrofy/domain/entities/debt.dart';
import 'package:masrofy/domain/repositories/record_store.dart';
import 'package:masrofy/domain/value_objects/money.dart';

import '../../../support/app_harness.dart';

void main() {
  setUp(setUpInMemoryApp);
  tearDown(serviceLocator.reset);

  Finder key(String value) => find.byKey(ValueKey(value));

  Future<Debt> stored() async =>
      (await serviceLocator<RecordStore<Debt>>().getAll()).single;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    // The scroll takes effect with the next frame.
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openDebts(WidgetTester tester) async {
    await pumpInMemoryApp(tester);
    serviceLocator<GoRouter>().go('/plan?tab=3');
    await tester.pumpAndSettle();
  }

  testWidgets('a circle from start to collecting the pot', (tester) async {
    await openDebts(tester);
    await tap(tester, key('circles-add-button'));

    // Nothing is saved without a name and an amount.
    await tap(tester, key('circle-save-button'));
    expect(find.text('Enter a name'), findsOneWidget);
    expect(await serviceLocator<RecordStore<Debt>>().getAll(), isEmpty);

    await tester.enterText(key('circle-name-field'), 'Family');
    await tester.enterText(key('circle-amount-field'), '1000');
    await tester.pumpAndSettle();
    // Ten turns by default.
    expect(
      tester.widget<Text>(key('circle-payout-preview')).data,
      contains('10,000'),
    );
    await tap(tester, key('circle-save-button'));
    expect((await stored()).circle!.turnCount, 10);
    expect(find.text('Paid 0 of 10'), findsOneWidget);

    await tap(tester, find.text('Family'));
    await tap(tester, key('circle-pay-button'));
    await tap(tester, key('circle-entry-save-button'));
    expect((await stored()).turnsPaid, 1);
    expect(find.textContaining('of yours'), findsOneWidget);

    await tap(tester, key('circle-collect-button'));
    await tap(tester, key('circle-entry-save-button'));
    final circle = await stored();
    expect(circle.isPayoutReceived, isTrue);
    expect(circle.net, Money.fromMajor(-9000));
    expect(find.textContaining('You still owe it'), findsOneWidget);
    // The pot is collected once.
    expect(key('circle-collect-button'), findsNothing);
  });

  testWidgets('fewer turns keep the other choices valid', (tester) async {
    await openDebts(tester);
    await tap(tester, key('circles-add-button'));
    await tester.enterText(key('circle-name-field'), 'Work');
    await tester.enterText(key('circle-amount-field'), '500');
    Future<void> choose(String field, String value) async {
      await tap(tester, key(field));
      await tap(tester, find.text(value).last);
    }

    await choose('circle-my-turn-field', '8');
    await choose('circle-turns-field', '5');
    expect(tester.takeException(), isNull);
    await tap(tester, key('circle-save-button'));
    final circle = (await stored()).circle!;
    expect(circle.turnCount, 5);
    expect(circle.myTurn, 5);
  });

  testWidgets('a running circle has no payment in the future', (tester) async {
    await openDebts(tester);
    await tap(tester, key('circles-add-button'));
    await tester.enterText(key('circle-name-field'), 'Office');
    await tester.enterText(key('circle-amount-field'), '1000');
    await tap(tester, key('circle-my-turn-field'));
    await tap(tester, find.text('6').last);
    await tap(tester, key('circle-paid-field'));
    await tap(tester, find.text('4').last);
    await tap(tester, key('circle-save-button'));

    final circle = await stored();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    expect(circle.turnsPaid, 4);
    for (final entry in circle.entries) {
      expect(entry.date.isBefore(today), isTrue);
    }
    // Four turns are over, so the first one was four months ago.
    expect(
      today.month - circle.circle!.startDate.month,
      anyOf(4, 4 - DateTime.monthsPerYear),
    );
  });

  testWidgets('deleting a circle can be undone', (tester) async {
    await openDebts(tester);
    await tap(tester, key('circles-add-button'));
    await tester.enterText(key('circle-name-field'), 'Family');
    await tester.enterText(key('circle-amount-field'), '1000');
    await tap(tester, key('circle-save-button'));
    await tap(tester, find.text('Family'));
    await tap(tester, find.byTooltip('Delete').first);
    await tap(tester, find.widgetWithText(FilledButton, 'Delete'));
    expect(await serviceLocator<RecordStore<Debt>>().getAll(), isEmpty);
    await tap(tester, find.text('Undo'));
    expect((await stored()).personName, 'Family');
  });
}
