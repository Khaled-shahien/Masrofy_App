import 'package:uuid/uuid.dart';

import '../../entities/account.dart';
import '../../entities/financial_transaction.dart';
import '../../entities/transaction_type.dart';
import '../../repositories/category_repository.dart';
import '../../repositories/record_store.dart';
import '../../repositories/transaction_repository.dart';
import '../../value_objects/money.dart';
import 'save_transaction.dart';

/// One category's share of a split purchase.
class SplitPart {
  const SplitPart({required this.categoryId, required this.amount});

  final String categoryId;
  final Money amount;
}

class SaveSplitInput {
  const SaveSplitInput({
    required this.parts,
    required this.date,
    this.groupId,
    this.accountId,
    this.note,
    this.receiptId,
    this.createdAt,
    this.replacesId,
  });

  /// Two or more parts, in display order.
  final List<SplitPart> parts;
  final DateTime date;

  /// Set when editing an existing split.
  final String? groupId;
  final String? accountId;
  final String? note;
  final String? receiptId;
  final DateTime? createdAt;

  /// A single transaction this split replaces (splitting an existing
  /// entry). It is removed only after the parts are written, and if that
  /// fails the parts are removed again, so the purchase is never counted
  /// twice.
  final String? replacesId;
}

/// Most parts one purchase can be split into.
const maxSplitParts = 10;

/// Saves an expense split across categories as one transaction per part
/// sharing a split group (DECISIONS D-043). Part IDs are `<group>_p<n>`;
/// editing overwrites them in one batch and then removes parts that no
/// longer exist, so a failure never leaves the purchase half-deleted.
class SaveSplitTransaction {
  SaveSplitTransaction({
    required TransactionRepository repository,
    required CategoryRepository categoryRepository,
    RecordStore<Account>? accounts,
    String Function()? generateId,
    DateTime Function()? now,
  }) : _repository = repository,
       _categories = categoryRepository,
       _accounts = accounts,
       _generateId = generateId ?? const Uuid().v4,
       _now = now ?? DateTime.now;

  final TransactionRepository _repository;
  final CategoryRepository _categories;
  final RecordStore<Account>? _accounts;
  final String Function() _generateId;
  final DateTime Function() _now;

  Future<void> call(SaveSplitInput input) async {
    final parts = input.parts;
    if (parts.length < 2 || parts.length > maxSplitParts) {
      throw const TransactionValidationException(
        TransactionValidationFailureReason.invalidAmount,
        'A split needs 2 to 10 parts.',
      );
    }
    for (final part in parts) {
      if (part.amount < Money.minInput || part.amount > Money.maxInput) {
        throw const TransactionValidationException(
          TransactionValidationFailureReason.invalidAmount,
          'Split part amount is out of range.',
        );
      }
      if (part.categoryId.trim().isEmpty) {
        throw const TransactionValidationException(
          TransactionValidationFailureReason.missingCategory,
          'Split part category is required.',
        );
      }
    }
    if (Money.sum(parts.map((p) => p.amount)) > Money.maxInput) {
      throw const TransactionValidationException(
        TransactionValidationFailureReason.invalidAmount,
        'Split total is out of range.',
      );
    }

    final categories = {
      for (final category in await _categories.getCategories(
        includeHidden: true,
      ))
        category.id: category,
    };
    for (final part in parts) {
      final category = categories[part.categoryId];
      if (category == null) {
        throw const TransactionValidationException(
          TransactionValidationFailureReason.unknownCategory,
          'Split part category does not exist.',
        );
      }
      if (category.type != TransactionType.expense) {
        throw const TransactionValidationException(
          TransactionValidationFailureReason.categoryTypeMismatch,
          'Only expenses can be split.',
        );
      }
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

    final group = input.groupId ?? 'split_${_generateId()}';
    final now = _now();
    final note = input.note?.trim();
    final written = [
      for (final (index, part) in parts.indexed)
        FinancialTransaction(
          id: '${group}_p$index',
          type: TransactionType.expense,
          amount: part.amount,
          categoryId: part.categoryId,
          date: input.date,
          note: note == null || note.isEmpty ? null : note,
          accountId: accountId,
          receiptId: input.receiptId,
          splitGroupId: group,
          // Microseconds keep the parts in order within the same day.
          createdAt: (input.createdAt ?? now).add(
            Duration(microseconds: index),
          ),
          updatedAt: now,
        ),
    ];
    await _repository.saveTransactions(written);

    final keep = {for (final t in written) t.id};
    final replaced = input.replacesId;
    if (replaced != null && !keep.contains(replaced)) {
      try {
        await _repository.deleteTransaction(replaced);
      } on Object {
        await _removeQuietly(keep);
        rethrow;
      }
    }
    for (final existing in await _repository.getTransactions()) {
      if (existing.splitGroupId == group && !keep.contains(existing.id)) {
        await _repository.deleteTransaction(existing.id);
      }
    }
  }

  /// Best-effort rollback of freshly written parts; the original error is
  /// what the caller sees.
  Future<void> _removeQuietly(Iterable<String> ids) async {
    for (final id in ids) {
      try {
        await _repository.deleteTransaction(id);
      } on Object {
        // Keep removing the rest.
      }
    }
  }
}
