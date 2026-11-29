import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/models/financial_transaction_model.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/entities/budget.dart';
import 'package:masrofy/domain/entities/budget_period.dart';
import 'package:masrofy/domain/entities/financial_transaction.dart';
import 'package:masrofy/domain/entities/report_filter.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/usecases/accounts/account_balances.dart';
import 'package:masrofy/domain/usecases/budgets/calculate_budget_progress.dart';
import 'package:masrofy/domain/usecases/dashboard/build_dashboard_summary.dart';
import 'package:masrofy/domain/usecases/reports/build_report.dart';
import 'package:masrofy/domain/value_objects/money.dart';

final _now = DateTime(2026, 11, 15, 12);

FinancialTransaction _tx(
  String id,
  int minor, {
  TransactionType type = TransactionType.expense,
  bool refund = false,
  String category = 'expense_clothing',
  DateTime? date,
}) => FinancialTransaction(
  id: id,
  type: type,
  amount: Money.minor(minor),
  categoryId: category,
  date: date ?? DateTime(2026, 11, 10),
  accountId: 'acc_cash',
  isRefund: refund,
  createdAt: _now,
  updatedAt: _now,
);

void main() {
  // Bought shoes for 1,000, returned them for 400.
  final purchase = _tx('buy', 100000);
  final refund = _tx('back', 40000, refund: true);
  final salary = _tx(
    'pay',
    900000,
    type: TransactionType.income,
    category: 'income_salary',
  );

  test('effects: refunds add to the balance and lower spending', () {
    expect(refund.balanceEffect, const Money.minor(40000));
    expect(refund.expenseEffect, const Money.minor(-40000));
    expect(refund.incomeEffect, Money.zero);
    expect(purchase.balanceEffect, const Money.minor(-100000));
    expect(salary.incomeEffect, const Money.minor(900000));
  });

  test('stored and read back; invalid refunds are rejected', () {
    final json = FinancialTransactionModel.fromDomain(refund).toJson();
    expect(json['isRefund'], isTrue);
    expect(
      FinancialTransactionModel.fromJson(json).toDomain(),
      refund,
    );
    // Ordinary records stay byte-identical (no new key).
    expect(
      FinancialTransactionModel.fromDomain(purchase).toJson(),
      isNot(contains('isRefund')),
    );
    expect(
      () => FinancialTransactionModel.fromJson({
        ...FinancialTransactionModel.fromDomain(salary).toJson(),
        'isRefund': true,
      }),
      throwsFormatException,
    );
    expect(
      () => FinancialTransactionModel.fromJson({...json, 'isRefund': 'yes'}),
      throwsFormatException,
    );
  });

  test('reports net refunds out of spending, never into income', () {
    final report = BuildReport(now: () => _now)(
      transactions: [purchase, refund, salary],
      filter: const ReportFilter(),
    );
    expect(report.summary.totalExpense, const Money.minor(60000));
    expect(report.summary.totalIncome, const Money.minor(900000));
    final clothing = report.categorySummaries.singleWhere(
      (c) => c.categoryId == 'expense_clothing',
    );
    expect(clothing.expenseAmount, const Money.minor(60000));
    expect(clothing.incomeAmount, Money.zero);
    expect(report.summary.highestExpenseTransaction?.id, 'buy');
  });

  test('dashboard and account balance agree with the refund', () {
    final summary = BuildDashboardSummary(now: () => _now)([
      purchase,
      refund,
      salary,
    ]);
    expect(summary.month.expense, const Money.minor(60000));
    expect(summary.month.income, const Money.minor(900000));

    final overview = buildAccountsOverview(
      accounts: [
        Account(
          id: 'acc_cash',
          name: 'Cash',
          kind: AccountKind.cash,
          openingBalance: Money.zero,
          colorValue: 0,
          iconKey: 'payments',
          createdAt: _now,
          updatedAt: _now,
        ),
      ],
      transactions: [purchase, refund, salary],
    );
    expect(overview.byId('acc_cash')!.balance, const Money.minor(840000));
  });

  test('budgets count refunds and never go below zero spent', () {
    final budget = Budget(
      id: 'b',
      categoryId: 'expense_clothing',
      amount: const Money.minor(80000),
      period: const BudgetPeriod(year: 2026, month: 11),
      createdAt: _now,
      updatedAt: _now,
    );
    const progress = CalculateBudgetProgress();
    expect(
      progress(
        budgets: [budget],
        transactions: [purchase, refund],
      ).single.spentAmount,
      const Money.minor(60000),
    );
    // Last month's purchase refunded this month: spent is 0, not -400.
    expect(
      progress(budgets: [budget], transactions: [refund]).single.spentAmount,
      Money.zero,
    );
  });
}
