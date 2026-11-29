import 'package:equatable/equatable.dart';

import '../value_objects/money.dart';
import 'transaction_type.dart';

/// How often a recurring payment repeats.
enum RecurrenceFrequency { weekly, monthly, yearly }

/// A bill, subscription, installment or regular income.
///
/// It is a reminder only: nothing is recorded until the user marks an
/// occurrence as paid, which saves a real transaction whose ID is derived
/// from the rule and the due date, so it can never be created twice
/// (DECISIONS D-030).
class RecurringPayment extends Equatable {
  const RecurringPayment({
    required this.id,
    required this.title,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.frequency,
    required this.startDate,
    required this.createdAt,
    required this.updatedAt,
    this.interval = 1,
    this.isVariableAmount = false,
    this.accountId,
    this.endDate,
    this.occurrenceLimit,
    this.skippedDates = const [],
    this.isPaused = false,
    this.note,
  });

  final String id;
  final String title;
  final TransactionType type;

  /// Expected amount; the actual one is confirmed when paid.
  final Money amount;
  final bool isVariableAmount;
  final String categoryId;
  final String? accountId;
  final RecurrenceFrequency frequency;

  /// Repeat every [interval] units of [frequency]; at least 1.
  final int interval;

  /// First due date (date only).
  final DateTime startDate;

  /// Last allowed due date (inclusive), if any.
  final DateTime? endDate;

  /// Total number of occurrences, e.g. 12 for a one-year installment plan.
  final int? occurrenceLimit;

  /// Due dates the user chose to skip.
  final List<DateTime> skippedDates;
  final bool isPaused;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  RecurringPayment copyWith({
    String? title,
    TransactionType? type,
    Money? amount,
    bool? isVariableAmount,
    String? categoryId,
    String? accountId,
    bool clearAccountId = false,
    RecurrenceFrequency? frequency,
    int? interval,
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    int? occurrenceLimit,
    bool clearOccurrenceLimit = false,
    List<DateTime>? skippedDates,
    bool? isPaused,
    String? note,
    bool clearNote = false,
    DateTime? updatedAt,
  }) {
    return RecurringPayment(
      id: id,
      title: title ?? this.title,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      isVariableAmount: isVariableAmount ?? this.isVariableAmount,
      categoryId: categoryId ?? this.categoryId,
      accountId: clearAccountId ? null : accountId ?? this.accountId,
      frequency: frequency ?? this.frequency,
      interval: interval ?? this.interval,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : endDate ?? this.endDate,
      occurrenceLimit: clearOccurrenceLimit
          ? null
          : occurrenceLimit ?? this.occurrenceLimit,
      skippedDates: skippedDates ?? this.skippedDates,
      isPaused: isPaused ?? this.isPaused,
      note: clearNote ? null : note ?? this.note,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    type,
    amount,
    isVariableAmount,
    categoryId,
    accountId,
    frequency,
    interval,
    startDate,
    endDate,
    occurrenceLimit,
    skippedDates,
    isPaused,
    note,
    createdAt,
    updatedAt,
  ];
}
