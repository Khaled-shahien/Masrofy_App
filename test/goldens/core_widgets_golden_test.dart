@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/theme/app_theme.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/category.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/widgets/empty_state.dart';
import 'package:masrofy/presentation/widgets/load_error_view.dart';
import 'package:masrofy/presentation/widgets/transactions/transaction_list_tile.dart';
import '../support/accounts_test_support.dart';

/// Visual regression for core reusable widgets in both languages (RTL/LTR)
/// and both themes. Regenerate deliberately on Windows with
/// `flutter test --tags golden --update-goldens` and review the diff.
void main() {
  const category = Category(
    id: 'expense_food_drink',
    type: TransactionType.expense,
    name: 'Food',
    localizationKey: 'categoryExpenseFoodAndDrink',
    iconKey: 'restaurant',
    colorValue: 0xFF2A9D8F,
    sortOrder: 0,
  );
  final day = DateTime(2026, 11, 10);
  final expense = FinancialTransaction(
    id: 'tx-1',
    type: TransactionType.expense,
    amount: const Money.minor(125050),
    categoryId: category.id,
    date: day,
    createdAt: day,
    updatedAt: day,
    accountId: LegacyAccountIds.vodafoneCash,
    note: 'Groceries',
  );
  final income = expense.copyWith(
    id: 'tx-2',
    type: TransactionType.income,
    amount: const Money.minor(1500000),
  );

  for (final locale in ['ar', 'en']) {
    for (final dark in [false, true]) {
      final variant = '${locale}_${dark ? 'dark' : 'light'}';

      testWidgets('core widgets ($variant)', (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(400, 1000);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          withTestAccounts(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: Locale(locale),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: _withGoldenFonts(
                dark ? AppTheme.dark() : AppTheme.light(),
              ),
              home: Scaffold(
                body: Builder(
                  builder: (context) => ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: Column(
                          children: [
                            TransactionListTile(
                              transaction: expense,
                              category: category,
                              onDelete: () {},
                            ),
                            TransactionListTile(
                              transaction: income,
                              category: null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: AppLocalizations.of(context).historyEmptyTitle,
                        body: AppLocalizations.of(context).historyEmptyBody,
                      ),
                      LoadErrorView(
                        title: AppLocalizations.of(
                          context,
                        ).transactionsLoadError,
                        onRetry: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
            cubit: testAccountsCubit(
              accounts: locale == 'en' ? englishTestAccounts : null,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile('goldens/core_widgets_$variant.png'),
        );
      });
    }
  }
}

/// The app uses the platform font; tests have none, so render with the
/// bundled Noto fonts (Arabic as fallback) to get readable goldens.
ThemeData _withGoldenFonts(ThemeData theme) {
  TextTheme apply(TextTheme textTheme) => textTheme.apply(
    fontFamily: 'NotoSans',
    fontFamilyFallback: const ['NotoSansArabic'],
  );
  return theme.copyWith(
    textTheme: apply(theme.textTheme),
    primaryTextTheme: apply(theme.primaryTextTheme),
  );
}
