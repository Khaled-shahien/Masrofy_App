import '../../entities/financial_transaction.dart';
import '../../entities/transaction_type.dart';
import '../../value_objects/money.dart';

/// Income and spending of [transactions]; refunds reduce spending.
({Money income, Money expense}) netTotals(
  Iterable<FinancialTransaction> transactions,
) {
  var income = Money.zero;
  var expense = Money.zero;
  for (final transaction in transactions) {
    if (transaction.type == TransactionType.income) {
      income += transaction.balanceEffect;
    } else {
      expense -= transaction.balanceEffect;
    }
  }
  return (income: income, expense: expense);
}
