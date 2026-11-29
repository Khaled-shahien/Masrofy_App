import 'package:equatable/equatable.dart';

import '../../core/text/numeral_normalizer.dart';
import '../value_objects/money.dart';
import 'category.dart';
import 'financial_transaction.dart';
import 'transaction_type.dart';

/// Immutable local filter used for transaction search and history views.
class TransactionFilter extends Equatable {
  const TransactionFilter({
    this.query = '',
    this.type,
    this.categoryId,
    this.accountId,
    this.startDate,
    this.endDate,
    this.minAmount,
    this.maxAmount,
    this.hasPersonName,
    this.hasNote,
  });

  final String query;
  final TransactionType? type;
  final String? categoryId;
  final String? accountId;
  final DateTime? startDate;
  final DateTime? endDate;
  final Money? minAmount;
  final Money? maxAmount;
  final bool? hasPersonName;
  final bool? hasNote;

  bool get isActive =>
      query.trim().isNotEmpty ||
      type != null ||
      categoryId != null ||
      accountId != null ||
      startDate != null ||
      endDate != null ||
      minAmount != null ||
      maxAmount != null ||
      hasPersonName != null ||
      hasNote != null;

  /// [searchLabels] maps category and account IDs to the names the user
  /// sees (e.g. Arabic category names, account names) so free-text search
  /// matches what is on screen, not only stored English names.
  bool matches(
    FinancialTransaction transaction, {
    required Category? category,
    Map<String, String> searchLabels = const {},
  }) {
    if (type != null && transaction.type != type) {
      return false;
    }
    if (categoryId != null && transaction.categoryId != categoryId) {
      return false;
    }
    if (accountId != null && transaction.accountId != accountId) {
      return false;
    }
    if (startDate != null && transaction.date.isBefore(_day(startDate!))) {
      return false;
    }
    if (endDate != null &&
        !transaction.date.isBefore(
          _nextDay(endDate!),
        )) {
      return false;
    }
    if (minAmount != null && transaction.amount < minAmount!) {
      return false;
    }
    if (maxAmount != null && transaction.amount > maxAmount!) {
      return false;
    }
    if (hasPersonName != null &&
        _isBlank(transaction.personName) == hasPersonName) {
      return false;
    }
    if (hasNote != null && _isBlank(transaction.note) == hasNote) {
      return false;
    }

    // Users may type Arabic-Indic digits when searching for an amount.
    final normalizedQuery = normalizeDigits(query.trim()).toLowerCase();
    if (normalizedQuery.isEmpty) {
      return true;
    }

    final fields = <String>[
      transaction.amount.toInputString(),
      transaction.note ?? '',
      transaction.personName ?? '',
      category?.name ?? '',
      category?.localizationKey ?? '',
      searchLabels[transaction.categoryId] ?? '',
      if (transaction.accountId case final accountId?)
        searchLabels[accountId] ?? '',
    ];
    return fields.any(
      (field) => field.toLowerCase().contains(normalizedQuery),
    );
  }

  TransactionFilter copyWith({
    String? query,
    TransactionType? type,
    String? categoryId,
    String? accountId,
    DateTime? startDate,
    DateTime? endDate,
    Money? minAmount,
    Money? maxAmount,
    bool? hasPersonName,
    bool? hasNote,
    bool clearType = false,
    bool clearCategory = false,
    bool clearAccountId = false,
    bool clearStartDate = false,
    bool clearEndDate = false,
    bool clearMinAmount = false,
    bool clearMaxAmount = false,
    bool clearHasPersonName = false,
    bool clearHasNote = false,
  }) {
    return TransactionFilter(
      query: query ?? this.query,
      type: clearType ? null : type ?? this.type,
      categoryId: clearCategory ? null : categoryId ?? this.categoryId,
      accountId: clearAccountId ? null : accountId ?? this.accountId,
      startDate: clearStartDate ? null : startDate ?? this.startDate,
      endDate: clearEndDate ? null : endDate ?? this.endDate,
      minAmount: clearMinAmount ? null : minAmount ?? this.minAmount,
      maxAmount: clearMaxAmount ? null : maxAmount ?? this.maxAmount,
      hasPersonName: clearHasPersonName
          ? null
          : hasPersonName ?? this.hasPersonName,
      hasNote: clearHasNote ? null : hasNote ?? this.hasNote,
    );
  }

  @override
  List<Object?> get props => [
    query,
    type,
    categoryId,
    accountId,
    startDate,
    endDate,
    minAmount,
    maxAmount,
    hasPersonName,
    hasNote,
  ];
}

DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);

bool _isBlank(String? value) => value == null || value.trim().isEmpty;

DateTime _nextDay(DateTime date) =>
    DateTime(date.year, date.month, date.day + 1);
