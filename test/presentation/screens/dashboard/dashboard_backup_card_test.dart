import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/settings/backup_history_store.dart';
import 'package:masrofy/di/service_locator.dart';
import 'package:masrofy/domain/repositories/transaction_repository.dart';

import '../../../support/app_harness.dart';

void main() {
  final card = find.byKey(const ValueKey('dashboard-backup-card'));

  setUp(() async {
    await setUpInMemoryApp();
    final now = DateTime.now();
    await serviceLocator<TransactionRepository>().saveTransactions([
      for (var i = 0; i < 12; i++)
        testExpense('t$i', 10, now.subtract(Duration(days: 10 + i))),
    ]);
  });
  tearDown(serviceLocator.reset);

  testWidgets('asks for a backup, and stays away once told "later"', (
    tester,
  ) async {
    await pumpInMemoryApp(tester);
    await tester.scrollUntilVisible(
      card,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.descendant(of: card, matching: find.textContaining('12')),
      findsOneWidget,
    );

    await tester.ensureVisible(
      find.byKey(const ValueKey('backup-reminder-later')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('backup-reminder-later')));
    await tester.pumpAndSettle();

    expect(card, findsNothing);
    expect(
      serviceLocator<BackupHistoryStore>().history.value.snoozedUntil,
      isNotNull,
    );
  });

  testWidgets('offers the same protected backup as Settings', (tester) async {
    await pumpInMemoryApp(tester);
    final save = find.byKey(const ValueKey('backup-reminder-save'));
    await tester.scrollUntilVisible(
      save,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('is not shown after a recent backup', (tester) async {
    await serviceLocator<BackupHistoryStore>().recordBackup(DateTime.now());
    await pumpInMemoryApp(tester);
    expect(card, findsNothing);
  });
}
