import 'package:flutter/material.dart';

import '../../../domain/entities/account_movement.dart';
import '../../../domain/entities/financial_transaction.dart';
import 'add_transaction_sheet.dart';

/// Opens the add/edit sheet for a transaction or a transfer.
Future<void> showAddTransactionSheet(
  BuildContext context, {
  TransactionEntryMode mode = TransactionEntryMode.expense,
  String? accountId,
  FinancialTransaction? transaction,
  AccountMovement? movement,
  FinancialTransaction? template,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => AddTransactionSheet(
      initialMode: mode,
      initialAccountId: accountId,
      initialTransaction: transaction,
      initialMovement: movement,
      template: template,
    ),
  );
}
