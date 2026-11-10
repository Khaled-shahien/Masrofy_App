import '../../domain/entities/financial_transaction.dart';
import '../widgets/transactions/transaction_formatters.dart';

class TransactionDayGroup {
  const TransactionDayGroup({
    required this.dayLabel,
    required this.transactions,
  });

  final String dayLabel;
  final List<FinancialTransaction> transactions;
}

List<TransactionDayGroup> groupTransactionsByDay(
  List<FinancialTransaction> transactions, {
  required String localeName,
}) {
  final groups = <TransactionDayGroup>[];
  DateTime? currentDay;

  // Input is sorted newest first; compare calendar days and format each
  // heading once per group rather than once per transaction (AUDIT M-8).
  for (final transaction in transactions) {
    final day = currentDay;
    if (day != null && groups.isNotEmpty && isSameDay(day, transaction.date)) {
      groups.last.transactions.add(transaction);
    } else {
      currentDay = transaction.date;
      groups.add(
        TransactionDayGroup(
          dayLabel: formatDay(transaction.date, localeName: localeName),
          transactions: [transaction],
        ),
      );
    }
  }

  return [
    for (final group in groups)
      TransactionDayGroup(
        dayLabel: group.dayLabel,
        transactions: List<FinancialTransaction>.unmodifiable(
          group.transactions,
        ),
      ),
  ];
}
