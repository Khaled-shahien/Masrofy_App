import '../../domain/entities/financial_transaction.dart';
import '../../domain/entities/transaction_type.dart';
import '../../domain/value_objects/money.dart';
import 'legacy_wallet_mapping.dart';
import 'money_json.dart';

/// Serializable local storage representation of a financial transaction.
class FinancialTransactionModel {
  const FinancialTransactionModel({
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
  });

  final String id;
  final TransactionType type;
  final Money amount;
  final String categoryId;
  final DateTime date;
  final String? note;
  final String? accountId;
  final String? personName;
  final String? recurringId;
  final bool isRefund;
  final String? receiptId;
  final String? splitGroupId;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory FinancialTransactionModel.fromJson(Map<String, dynamic> json) {
    final typeValue = json['type'];
    final date = _requiredDate(json['date'], 'date');
    final createdAt = _optionalDate(json['createdAt']) ?? date;
    final updatedAt = _optionalDate(json['updatedAt']) ?? createdAt;

    _validateNullableString(typeValue, 'type');
    _validateNullableString(json['accountId'], 'accountId');
    _validateNullableString(json['recurringId'], 'recurringId');
    _validateNullableString(json['receiptId'], 'receiptId');
    _validateNullableString(json['splitGroupId'], 'splitGroupId');
    final refund = json['isRefund'];
    if (refund != null && refund is! bool) {
      throw const FormatException('Invalid isRefund.');
    }
    final type = _enumFromName(
      TransactionType.values,
      typeValue as String?,
      TransactionType.expense,
    );
    if (refund == true && type != TransactionType.expense) {
      throw const FormatException('Only expenses can be refunded.');
    }
    if (refund == true && json['splitGroupId'] != null) {
      throw const FormatException('A refund cannot be part of a split.');
    }

    return FinancialTransactionModel(
      id: _requiredString(json, 'id'),
      type: type,
      amount: readMoney(json, 'amount'),
      categoryId: _requiredString(json, 'categoryId'),
      date: date,
      note: json['note'] as String?,
      // Schema ≤ 4 stored a wallet enum name (DECISIONS D-026).
      accountId:
          json['accountId'] as String? ?? legacyWalletAccountId(json['wallet']),
      personName: json['personName'] as String?,
      recurringId: json['recurringId'] as String?,
      isRefund: refund == true,
      receiptId: json['receiptId'] as String?,
      splitGroupId: json['splitGroupId'] as String?,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory FinancialTransactionModel.fromDomain(
    FinancialTransaction transaction,
  ) {
    return FinancialTransactionModel(
      id: transaction.id,
      type: transaction.type,
      amount: transaction.amount,
      categoryId: transaction.categoryId,
      date: transaction.date,
      note: transaction.note,
      accountId: transaction.accountId,
      personName: transaction.personName,
      recurringId: transaction.recurringId,
      isRefund: transaction.isRefund,
      receiptId: transaction.receiptId,
      splitGroupId: transaction.splitGroupId,
      createdAt: transaction.createdAt,
      updatedAt: transaction.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'type': type.name,
      'amountMinor': amount.minorUnits,
      'categoryId': categoryId,
      'date': date.toIso8601String(),
      'note': note,
      'accountId': accountId,
      'personName': personName,
      'recurringId': ?recurringId,
      if (isRefund) 'isRefund': true,
      'receiptId': ?receiptId,
      'splitGroupId': ?splitGroupId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  FinancialTransaction toDomain() {
    return FinancialTransaction(
      id: id,
      type: type,
      amount: amount,
      categoryId: categoryId,
      date: date,
      note: note,
      accountId: accountId,
      personName: personName,
      recurringId: recurringId,
      isRefund: isRefund,
      receiptId: receiptId,
      splitGroupId: splitGroupId,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

DateTime _requiredDate(Object? value, String fieldName) {
  final parsed = _optionalDate(value);
  if (parsed == null) {
    throw FormatException('Invalid or missing $fieldName.');
  }
  return parsed;
}

DateTime? _optionalDate(Object? value) {
  if (value is! String) {
    return null;
  }
  return DateTime.tryParse(value);
}

String _requiredString(Map<String, dynamic> json, String fieldName) {
  final value = json[fieldName];
  if (value is String && value.isNotEmpty) {
    return value;
  }
  throw FormatException('Invalid or missing $fieldName.');
}

T _enumFromName<T extends Enum>(
  List<T> values,
  String? name,
  T fallback,
) {
  if (name == null) {
    return fallback;
  }

  for (final value in values) {
    if (value.name == name) {
      return value;
    }
  }

  throw const FormatException('Invalid enum value for storage record.');
}

void _validateNullableString(Object? value, String fieldName) {
  if (value != null && value is! String) {
    throw FormatException('Invalid enum value for $fieldName.');
  }
}
