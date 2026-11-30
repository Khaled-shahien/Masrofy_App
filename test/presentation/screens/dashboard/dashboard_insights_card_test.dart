import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/theme/app_theme.dart';
import 'package:masrofy/data/catalog/default_category_catalog.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/screens/dashboard/dashboard_insights_card.dart';

FinancialTransaction _spend(String id, String category, DateTime d, int p) =>
    FinancialTransaction(
      id: id,
      type: TransactionType.expense,
      amount: Money.minor(p * 100),
      categoryId: category,
      date: d,
      createdAt: d,
      updatedAt: d,
    );

void main() {
  final data = [
    _spend('a', 'expense_food_drink', DateTime(2026, 10, 3), 1000),
    _spend('b', 'expense_food_drink', DateTime(2026, 11, 3), 2000),
    _spend('c', 'expense_transport', DateTime(2026, 11, 16), 300),
    _spend('d', 'expense_transport', DateTime(2026, 11, 17), 200),
  ];

  Future<void> pump(WidgetTester tester, String locale, double scale) {
    return tester.pumpWidget(
      MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: DashboardInsightsCard(
              transactions: data,
              categoriesById: {
                for (final c in defaultCategories) c.id: c,
              },
              now: () => DateTime(2026, 11, 18),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('says what changed in plain words', (tester) async {
    await pump(tester, 'en', 1);
    expect(
      find.textContaining('100% more than the same days last month'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Most of your spending this week'),
      findsOneWidget,
    );
  });

  testWidgets('fits at 200 % text in Arabic', (tester) async {
    await pump(tester, 'ar', 2);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('dashboard-insights-card')), findsOne);
  });

  testWidgets('hidden when there is nothing to say', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DashboardInsightsCard(
          transactions: const [],
          categoriesById: const {},
          now: () => DateTime(2026, 11, 18),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('dashboard-insights-card')), findsNothing);
  });
}
