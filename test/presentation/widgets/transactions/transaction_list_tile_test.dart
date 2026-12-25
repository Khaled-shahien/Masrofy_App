import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/theme/app_theme.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/category.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/widgets/transactions/transaction_list_tile.dart';
import '../../../support/accounts_test_support.dart';

void main() {
  testWidgets('confirms before deleting a transaction', (tester) async {
    var deleted = false;

    await _pumpTile(tester, onDelete: () => deleted = true);

    expect(find.textContaining('Cash'), findsOneWidget);

    // Swipe towards the start of the row, as in a left-to-right layout.
    final row = find.byKey(const ValueKey('swipe-tx-1'));
    await tester.fling(row, const Offset(-400, 0), 1200);
    await tester.pumpAndSettle();

    expect(find.text('Delete this transaction?'), findsOneWidget);
    expect(deleted, isFalse);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(deleted, isTrue);
  });

  testWidgets('cancelling the question keeps the transaction', (tester) async {
    var deleted = false;
    await _pumpTile(tester, onDelete: () => deleted = true);

    await tester.fling(
      find.byKey(const ValueKey('swipe-tx-1')),
      const Offset(-400, 0),
      1200,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(deleted, isFalse);
    expect(find.byType(TransactionListTile), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
  });

  testWidgets('screen readers can delete without the swipe', (tester) async {
    final semantics = tester.ensureSemantics();
    var deleted = false;
    await _pumpTile(tester, onDelete: () => deleted = true);

    final node = tester.getSemantics(find.text('Food'));
    final action = CustomSemanticsAction.getIdentifier(
      const CustomSemanticsAction(label: 'Delete transaction'),
    );
    expect(node.getSemanticsData().customSemanticsActionIds, contains(action));
    tester.semantics.customAction(
      find.semantics.byLabel(RegExp('Food')),
      const CustomSemanticsAction(label: 'Delete transaction'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(deleted, isTrue);
    semantics.dispose();
  });
}

Future<void> _pumpTile(
  WidgetTester tester, {
  required VoidCallback onDelete,
}) async {
  await tester.pumpWidget(
    withTestAccounts(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: Card(
              child: TransactionListTile(
                transaction: _transaction(),
                category: _category(),
                onDelete: onDelete,
              ),
            ),
          ),
        ),
      ),
      cubit: testAccountsCubit(accounts: englishTestAccounts),
    ),
  );
  await tester.pump();
}

Category _category() {
  return const Category(
    id: 'food',
    type: TransactionType.expense,
    name: 'Food',
    localizationKey: null,
    iconKey: 'restaurant',
    colorValue: 0xFF2A9D8F,
    sortOrder: 0,
  );
}

FinancialTransaction _transaction() {
  return FinancialTransaction(
    id: 'tx-1',
    type: TransactionType.expense,
    amount: Money.fromMajor(125),
    categoryId: 'food',
    accountId: LegacyAccountIds.cash,
    note: 'Lunch',
    date: DateTime(2026, 7, 12),
    createdAt: DateTime(2026, 7, 12),
    updatedAt: DateTime(2026, 7, 12),
  );
}
