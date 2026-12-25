import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:masrofy/data/catalog/default_category_catalog.dart';
import 'package:masrofy/data/datasources/decode_cache.dart';
import 'package:masrofy/data/models/financial_transaction_model.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/budget.dart';
import 'package:masrofy/domain/entities/budget_period.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/report_filter.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/accounts/account_balances.dart';
import 'package:masrofy/domain/usecases/accounts/balance_history.dart';
import 'package:masrofy/domain/usecases/budgets/calculate_budget_progress.dart';
import 'package:masrofy/domain/usecases/calendar/month_calendar.dart';
import 'package:masrofy/domain/usecases/dashboard/build_dashboard_summary.dart';
import 'package:masrofy/domain/usecases/insights/month_review.dart';
import 'package:masrofy/domain/usecases/insights/spending_insights.dart';
import 'package:masrofy/domain/usecases/outlook/spending_outlook.dart';
import 'package:masrofy/domain/usecases/reports/build_report.dart';
import 'package:masrofy/domain/usecases/transactions/quick_entry.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/presentation/models/transaction_day_group.dart';
import 'package:masrofy/presentation/models/transaction_row.dart';

/// Timing guard for a heavy user: 10,000 transactions (about 5 years of
/// daily entries). Budgets are generous (CI machines vary); the printed
/// timings are the evidence recorded in PHASE_06_PERFORMANCE_REPORT.md.
void main() {
  const count = 10000;
  final now = DateTime(2026, 11, 30, 12);
  final expenseIds = [
    for (final c in defaultCategories)
      if (c.type == TransactionType.expense) c.id,
  ];
  final accounts = [
    for (final id in ['a', 'b', 'c'])
      Account(
        id: id,
        name: id,
        kind: AccountKind.cash,
        openingBalance: Money.zero,
        colorValue: 0,
        iconKey: 'payments',
        createdAt: now,
        updatedAt: now,
      ),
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
        accountId: ['a', 'b', 'c'][i % 3],
        createdAt: now,
        updatedAt: now,
      ),
  ];

  final timings = <String, int>{};

  /// [budgetMs] `null` records the timing without a limit.
  void measure(String name, void Function() run, {int? budgetMs = 1500}) {
    final watch = Stopwatch()..start();
    run();
    watch.stop();
    timings[name] = watch.elapsedMilliseconds;
    if (budgetMs == null) {
      return;
    }
    expect(
      watch.elapsedMilliseconds,
      lessThan(budgetMs),
      reason: '$name took ${watch.elapsedMilliseconds} ms',
    );
  }

  setUpAll(() => initializeDateFormatting('ar'));

  tearDownAll(() {
    // ignore: avoid_print
    print('large history timings (ms, $count transactions): $timings');
  });

  test('storage decode: cold, then warm through the cache', () {
    final raw = <String, String>{
      for (final t in transactions)
        t.id: jsonEncode(FinancialTransactionModel.fromDomain(t).toJson()),
    };
    final cache = DecodeCache<FinancialTransactionModel>(
      FinancialTransactionModel.fromJson,
    );
    // Cold decode is dominated by parsing local date-times, which is much
    // slower on a Windows host than on Android (0.66 s per 10,000 on an
    // emulator, see integration_test/large_history_benchmark_test.dart), so
    // here it is recorded, not limited. The warm path guards the cache.
    measure('decode cold', () => cache.decodeAll(raw), budgetMs: null);
    measure('decode warm', () => cache.decodeAll(raw), budgetMs: 300);
  });

  test('dashboard, balances, reports, budgets, insights, calendar', () {
    measure(
      'dashboard summary',
      () => BuildDashboardSummary(now: () => now)(transactions),
    );
    measure(
      'account balances',
      () => buildAccountsOverview(
        accounts: accounts,
        transactions: transactions,
      ),
    );
    measure(
      'monthly report',
      () => BuildReport(now: () => now)(
        transactions: transactions,
        filter: const ReportFilter(),
      ),
    );
    measure(
      'budget progress (20 budgets)',
      () => const CalculateBudgetProgress()(
        budgets: [
          for (final (i, id) in expenseIds.take(20).indexed)
            Budget(
              id: 'b$i',
              categoryId: id,
              amount: const Money.minor(100000),
              period: BudgetPeriod.fromDate(now),
              createdAt: now,
              updatedAt: now,
            ),
        ],
        transactions: transactions,
        reference: now,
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
    measure(
      'history day groups',
      () => groupTransactionsByDay(transactions, localeName: 'ar'),
    );
  });

  test('outlook, month review, balance history, split rows, learning', () {
    // Every third entry has one of 300 notes, as someone with habits.
    final noted = [
      for (final (i, t) in transactions.indexed)
        i % 3 == 0 ? t.copyWith(note: 'note ${i % 900}') : t,
    ];
    final overview = buildAccountsOverview(
      accounts: accounts,
      transactions: transactions,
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
    measure('split rows', () => groupSplitParts(transactions));
    measure('learned categories', () => learnedCategories(noted));
  });
}
