import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:masrofy/data/catalog/default_category_catalog.dart';
import 'package:masrofy/data/datasources/decode_cache.dart';
import 'package:masrofy/data/models/financial_transaction_model.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/report_filter.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/accounts/account_balances.dart';
import 'package:masrofy/domain/usecases/accounts/balance_history.dart';
import 'package:masrofy/domain/usecases/calendar/month_calendar.dart';
import 'package:masrofy/domain/usecases/dashboard/build_dashboard_summary.dart';
import 'package:masrofy/domain/usecases/insights/month_review.dart';
import 'package:masrofy/domain/usecases/insights/spending_insights.dart';
import 'package:masrofy/domain/usecases/outlook/spending_outlook.dart';
import 'package:masrofy/domain/usecases/reports/build_report.dart';
import 'package:masrofy/domain/value_objects/money.dart';

/// On-device timings for 10,000 transactions (run on an emulator or phone
/// with `flutter test integration_test/large_history_benchmark_test.dart
/// -d DEVICE_ID`). Results are printed and recorded in
/// docs/production/PHASE_06_PERFORMANCE_REPORT.md.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('large history on device', () {
    const count = 10000;
    final now = DateTime(2026, 11, 30, 12);
    final expenseIds = [
      for (final c in defaultCategories)
        if (c.type == TransactionType.expense) c.id,
    ];
    final transactions = [
      for (var i = 0; i < count; i++)
        FinancialTransaction(
          id: 't$i',
          type: i % 10 == 0 ? TransactionType.income : TransactionType.expense,
          amount: Money.minor(100 + (i * 37) % 50000),
          categoryId: i % 10 == 0
              ? 'income_salary'
              : expenseIds[i % expenseIds.length],
          date: DateTime(now.year, now.month, now.day - i ~/ 6),
          accountId: 'a',
          createdAt: now,
          updatedAt: now,
        ),
    ];
    final raw = <String, String>{
      for (final t in transactions)
        t.id: jsonEncode(FinancialTransactionModel.fromDomain(t).toJson()),
    };
    final timings = <String, int>{};
    void measure(String name, void Function() run) {
      final watch = Stopwatch()..start();
      run();
      timings[name] = watch.elapsedMilliseconds;
    }

    final cache = DecodeCache<FinancialTransactionModel>(
      FinancialTransactionModel.fromJson,
    );
    measure('decode cold', () => cache.decodeAll(raw));
    measure('decode warm', () => cache.decodeAll(raw));
    measure(
      'dashboard summary',
      () => BuildDashboardSummary(now: () => now)(transactions),
    );
    measure(
      'monthly report',
      () => BuildReport(now: () => now)(
        transactions: transactions,
        filter: const ReportFilter(),
      ),
    );
    measure(
      'insights',
      () => buildSpendingInsights(transactions: transactions, now: now),
    );
    measure(
      'calendar month',
      () => buildMonthCalendar(
        month: now,
        transactions: transactions,
        rules: const [],
        today: now,
      ),
    );
    final accounts = [
      Account(
        id: 'a',
        name: 'a',
        kind: AccountKind.cash,
        openingBalance: Money.zero,
        colorValue: 0,
        iconKey: 'payments',
        createdAt: now,
        updatedAt: now,
      ),
    ];
    late final AccountsOverview overview;
    measure(
      'account balances',
      () => overview = buildAccountsOverview(
        accounts: accounts,
        transactions: transactions,
      ),
    );
    measure(
      'spending outlook',
      () => buildSpendingOutlook(
        overview: overview,
        rules: const [],
        transactions: transactions,
        now: now,
      ),
    );
    measure(
      'month review',
      () => buildMonthReview(transactions: transactions, month: now),
    );
    measure(
      'balance history',
      () => buildBalanceHistory(
        accounts: accounts,
        transactions: transactions,
        now: now,
      ),
    );
    // ignore: avoid_print
    print('DEVICE_TIMINGS $timings');
    expect(timings, isNotEmpty);
  });
}
