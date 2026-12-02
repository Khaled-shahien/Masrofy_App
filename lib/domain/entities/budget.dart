import 'package:equatable/equatable.dart';

import '../value_objects/calendar_week.dart';
import '../value_objects/money.dart';
import 'budget_period.dart';

/// How long one budget limit lasts (DECISIONS D-036).
enum BudgetCadence {
  /// One calendar month ([Budget.period]); a new record per month.
  monthly,

  /// Every week from [Budget.startDate] on, until archived or deleted.
  weekly,

  /// One fixed range, [Budget.startDate] to [Budget.endDate] inclusive.
  custom,
}

/// A half-open range of local calendar days: `[start, endExclusive)`.
class BudgetWindow extends Equatable {
  const BudgetWindow(this.start, this.endExclusive);

  final DateTime start;
  final DateTime endExclusive;

  /// Last day included in the window.
  DateTime get lastDay =>
      DateTime(endExclusive.year, endExclusive.month, endExclusive.day - 1);

  /// Both bounds are local midnights, so comparing [date] directly gives
  /// the same answer as comparing its calendar day, without building a
  /// new local DateTime per call (hot path for large histories).
  bool contains(DateTime date) =>
      !date.isBefore(start) && date.isBefore(endExclusive);

  bool overlaps(BudgetWindow other) =>
      start.isBefore(other.endExclusive) && other.start.isBefore(endExclusive);

  @override
  List<Object?> get props => [start, endExclusive];
}

/// A spending limit for one expense category.
class Budget extends Equatable {
  const Budget({
    required this.id,
    required this.categoryId,
    required this.amount,
    required this.period,
    required this.createdAt,
    required this.updatedAt,
    this.note,
    this.isArchived = false,
    this.cadence = BudgetCadence.monthly,
    this.startDate,
    this.endDate,
  }) : assert(
         cadence == BudgetCadence.monthly || startDate != null,
         'Weekly and custom budgets need a start date.',
       ),
       assert(
         cadence != BudgetCadence.custom || endDate != null,
         'Custom budgets need an end date.',
       );

  final String id;
  final String categoryId;
  final Money amount;

  /// The month of a monthly budget; for weekly and custom budgets, the
  /// month of [startDate] (kept so older readers still find a month).
  final BudgetPeriod period;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? note;
  final bool isArchived;
  final BudgetCadence cadence;

  /// First day (weekly: the first week's start; custom: range start).
  final DateTime? startDate;

  /// Last day of a custom budget (inclusive).
  final DateTime? endDate;

  /// Whether the budget counts in [month] (the month the user is viewing).
  bool appliesToMonth(BudgetPeriod month) {
    final view = BudgetWindow(month.start, month.endExclusive);
    return switch (cadence) {
      BudgetCadence.monthly => period == month,
      BudgetCadence.weekly => _day(startDate!).isBefore(view.endExclusive),
      BudgetCadence.custom => customWindow!.overlaps(view),
    };
  }

  /// The custom range, or `null` for other cadences.
  BudgetWindow? get customWindow => cadence == BudgetCadence.custom
      ? BudgetWindow(
          _day(startDate!),
          DateTime(endDate!.year, endDate!.month, endDate!.day + 1),
        )
      : null;

  /// The span whose spending counts against the limit around [reference]:
  /// its month, the week containing [reference] (never before the first
  /// week), or the custom range.
  BudgetWindow windowFor(DateTime reference, {required int firstWeekday}) {
    switch (cadence) {
      case BudgetCadence.monthly:
        return BudgetWindow(period.start, period.endExclusive);
      case BudgetCadence.weekly:
        final first = _day(startDate!);
        final day = _day(reference).isBefore(first) ? first : reference;
        return BudgetWindow(
          startOfWeek(day, firstWeekday: firstWeekday),
          startOfNextWeek(day, firstWeekday: firstWeekday),
        );
      case BudgetCadence.custom:
        return customWindow!;
    }
  }

  Budget copyWith({
    String? id,
    String? categoryId,
    Money? amount,
    BudgetPeriod? period,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? note,
    bool? isArchived,
    BudgetCadence? cadence,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return Budget(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      period: period ?? this.period,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      note: note ?? this.note,
      isArchived: isArchived ?? this.isArchived,
      cadence: cadence ?? this.cadence,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
    );
  }

  @override
  List<Object?> get props => [
    id,
    categoryId,
    amount,
    period,
    createdAt,
    updatedAt,
    note,
    isArchived,
    cadence,
    startDate,
    endDate,
  ];
}

DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);
