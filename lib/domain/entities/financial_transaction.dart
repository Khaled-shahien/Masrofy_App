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
  });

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
  final DateTime createdAt;
  final DateTime updatedAt;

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
      recurringId: recurringId ?? this.recurringId,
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
    createdAt,
    updatedAt,
  ];
}
