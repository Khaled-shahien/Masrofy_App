import '../../entities/budget.dart';
import '../../entities/budget_progress.dart';
import '../../entities/financial_transaction.dart';
import '../../entities/transaction_type.dart';
import '../../value_objects/money.dart';
import 'budget_rules.dart';

/// Calculates budget consumption from real expense transactions.
class CalculateBudgetProgress {
  const CalculateBudgetProgress();

  /// [reference] picks the week of weekly budgets (usually today, or the
  /// nearest day of the month being viewed); [firstWeekday] follows
  /// DECISIONS D-011.
  List<BudgetProgress> call({
    required Iterable<Budget> budgets,
    required Iterable<FinancialTransaction> transactions,
    DateTime? reference,
    int firstWeekday = DateTime.monday,
  }) {
    final day = reference ?? DateTime.now();
    final list = budgets.toList(growable: false);
    if (list.isEmpty) {
      return const [];
    }
    // One pass over the history; each budget then reads only its category.
    final byCategory = <String, List<FinancialTransaction>>{
      for (final budget in list) budget.categoryId: [],
    };
    for (final transaction in transactions) {
      if (transaction.type == TransactionType.expense) {
        byCategory[transaction.categoryId]?.add(transaction);
      }
    }

    return list
        .map((budget) {
          final window = budget.windowFor(day, firstWeekday: firstWeekday);
          var spent = byCategory[budget.categoryId]!
              .where((transaction) => window.contains(transaction.date))
              .fold<Money>(
                Money.zero,
                (total, transaction) => total + transaction.expenseEffect,
              );
          // A refund larger than this period's spending does not make the
          // budget "more than empty".
          if (spent.isNegative) {
            spent = Money.zero;
          }
          final ratio = spent.ratioTo(budget.amount);
          final remaining = budget.amount - spent;
          return BudgetProgress(
            budget: budget,
            spentAmount: spent,
            remainingAmount: remaining,
            progressRatio: ratio,
            status: _statusFor(ratio),
            window: window,
          );
        })
        .toList(growable: false);
  }

  BudgetStatus _statusFor(double ratio) {
    if (ratio >= 1) {
      return BudgetStatus.exceeded;
    }
    if (ratio >= BudgetRules.approachingLimitRatio) {
      return BudgetStatus.approaching;
    }
    return BudgetStatus.safe;
  }
}
