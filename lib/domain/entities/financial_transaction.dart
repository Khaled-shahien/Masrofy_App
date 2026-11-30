import 'package:equatable/equatable.dart';

import '../value_objects/money.dart';
import 'transaction_type.dart';

/// A locally stored income or expense entry.
class FinancialTransaction extends Equatable {
  const FinancialTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.date,
    required this.createdAt,
    required this.updatedAt,
    this.note,
    this.accountId,
    this.personName,
    this.recurringId,
    this.isRefund = false,
    this.receiptId,
    this.splitGroupId,
  }) : assert(
         !isRefund || type == TransactionType.expense,
         'Only expenses can be refunded.',
       );

  final String id;
  final TransactionType type;
  final Money amount;
  final String categoryId;
  final DateTime date;
  final String? note;

  /// The account the money came from or went to; `null` when unassigned.
  final String? accountId;
  final String? personName;

  /// The recurring payment this transaction pays, if any.
  final String? recurringId;

  /// Money given back for an expense (DECISIONS D-035): it stays in the
  /// expense category, lowers that category's spending and adds to the
  /// account. It is never income.
  final bool isRefund;

  /// A receipt photo stored on this device (DECISIONS D-037); it may be
  /// missing after a restore on another phone.
  final String? receiptId;

  /// Parts of one split purchase share this ID (DECISIONS D-043). Each part
  /// is a normal expense, so totals, budgets and reports need no special
  /// case; the UI edits and deletes the parts together.
  final String? splitGroupId;

  bool get isSplit => splitGroupId != null;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Change to the account balance: + for income and refunds.
  Money get balanceEffect => switch (type) {
    TransactionType.income => amount,
    TransactionType.expense => isRefund ? amount : -amount,
  };

  /// Contribution to spending totals: negative for refunds, zero for income.
  Money get expenseEffect => switch (type) {
    TransactionType.income => Money.zero,
    TransactionType.expense => isRefund ? -amount : amount,
  };

  /// Contribution to income totals (refunds are not income).
  Money get incomeEffect =>
      type == TransactionType.income ? amount : Money.zero;

  FinancialTransaction copyWith({
    String? id,
    TransactionType? type,
    Money? amount,
    String? categoryId,
    DateTime? date,
    String? note,
    String? accountId,
    bool clearAccountId = false,
    String? personName,
    String? recurringId,
    bool clearRecurringId = false,
    bool? isRefund,
    String? receiptId,
    bool clearReceiptId = false,
    String? splitGroupId,
    bool clearSplitGroupId = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FinancialTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      note: note ?? this.note,
      accountId: clearAccountId ? null : accountId ?? this.accountId,
      personName: personName ?? this.personName,
      recurringId: clearRecurringId ? null : recurringId ?? this.recurringId,
      isRefund: isRefund ?? this.isRefund,
      receiptId: clearReceiptId ? null : receiptId ?? this.receiptId,
      splitGroupId: clearSplitGroupId
          ? null
          : splitGroupId ?? this.splitGroupId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    type,
    amount,
    categoryId,
    date,
    note,
    accountId,
    personName,
    recurringId,
    isRefund,
    receiptId,
    splitGroupId,
    createdAt,
    updatedAt,
  ];
}
