import 'package:uuid/uuid.dart';

import '../../entities/account.dart';
import '../../entities/financial_transaction.dart';
import '../../entities/transaction_type.dart';
import '../../repositories/category_repository.dart';
import '../../repositories/record_store.dart';
import '../../repositories/transaction_repository.dart';
import '../../value_objects/money.dart';

enum TransactionValidationFailureReason {
  invalidAmount,
  missingCategory,
  unknownCategory,
  categoryTypeMismatch,
  unknownAccount,

  /// Only expenses can be refunds.
  refundNotExpense,
}

class SaveTransactionInput {
  const SaveTransactionInput({
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.date,
    this.id,
    this.createdAt,
    this.note,
    this.accountId,
    this.personName,
    this.recurringId,
    this.isRefund = false,
    this.receiptId,
  });

  final String? id;
  final TransactionType type;
  final Money amount;
  final String categoryId;
  final DateTime date;
  final DateTime? createdAt;
  final String? note;
  final String? accountId;
  final String? personName;
  final String? recurringId;
  final bool isRefund;
  final String? receiptId;
}

class TransactionValidationException implements Exception {
  const TransactionValidationException(this.reason, this.message);

  final TransactionValidationFailureReason reason;
  final String message;
}

class SaveTransaction {
  SaveTransaction({
    required this._repository,
    required CategoryRepository categoryRepository,
    this._accounts,
    String Function()? generateId,
    DateTime Function()? now,
  }) : _categoryRepository = categoryRepository,
       _generateId = generateId ?? const Uuid().v4,
       _now = now ?? DateTime.now;

  final TransactionRepository _repository;
  final CategoryRepository _categoryRepository;

  /// When provided, the chosen account must exist.
  final RecordStore<Account>? _accounts;
  final String Function() _generateId;
  final DateTime Function() _now;

  Future<void> call(SaveTransactionInput input) async {
    final amount = input.amount;
    if (amount < Money.minInput || amount > Money.maxInput) {
      throw const TransactionValidationException(
        TransactionValidationFailureReason.invalidAmount,
        'Transaction amount is out of range.',
      );
    }
    if (input.isRefund && input.type != TransactionType.expense) {
      throw const TransactionValidationException(
        TransactionValidationFailureReason.refundNotExpense,
        'Only expenses can be refunds.',
      );
    }
    if (input.categoryId.trim().isEmpty) {
      throw const TransactionValidationException(
        TransactionValidationFailureReason.missingCategory,
        'Transaction category is required.',
      );
    }
    final categories = await _categoryRepository.getCategories(
      includeHidden: true,
    );
    final category = categories.where(
      (category) => category.id == input.categoryId,
    );
    final matchedCategory = category.isEmpty ? null : category.first;
    if (matchedCategory == null) {
      throw const TransactionValidationException(
        TransactionValidationFailureReason.unknownCategory,
        'Transaction category does not exist.',
      );
    }
    if (matchedCategory.type != input.type) {
      throw const TransactionValidationException(
        TransactionValidationFailureReason.categoryTypeMismatch,
        'Transaction category does not match the transaction type.',
      );
    }

    final accountId = input.accountId;
    final accounts = _accounts;
    if (accountId != null && accounts != null) {
      final known = await accounts.getAll();
      if (!known.any((account) => account.id == accountId)) {
        throw const TransactionValidationException(
          TransactionValidationFailureReason.unknownAccount,
          'Transaction account does not exist.',
        );
      }
    }

    final now = _now();
    return _repository.saveTransaction(
      FinancialTransaction(
        id: input.id ?? _generateId(),
        type: input.type,
        amount: amount,
        categoryId: input.categoryId,
        date: input.date,
        note: _blankToNull(input.note),
        accountId: input.accountId,
        personName: _blankToNull(input.personName),
        recurringId: input.recurringId,
        isRefund: input.isRefund,
        receiptId: input.receiptId,
        createdAt: input.createdAt ?? now,
        updatedAt: now,
      ),
    );
  }
}

String? _blankToNull(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
