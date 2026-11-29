import 'package:equatable/equatable.dart';

import '../value_objects/money.dart';

/// A contribution (positive) or withdrawal (negative) toward a goal.
class GoalEntry extends Equatable {
  const GoalEntry({
    required this.id,
    required this.amount,
    required this.date,
    this.note,
  });

  final String id;

  /// Signed; never zero.
  final Money amount;
  final DateTime date;
  final String? note;

  @override
  List<Object?> get props => [id, amount, date, note];
}

/// A virtual savings goal: entries never change account balances
/// (DECISIONS D-029).
class SavingsGoal extends Equatable {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.target,
    required this.iconKey,
    required this.colorValue,
    required this.entries,
    required this.createdAt,
    required this.updatedAt,
    this.deadline,
    this.linkedAccountId,
    this.isArchived = false,
  });

  final String id;
  final String name;
  final Money target;
  final String iconKey;
  final int colorValue;
  final List<GoalEntry> entries;
  final DateTime? deadline;

  /// Informational: where the user says the money is kept.
  final String? linkedAccountId;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  Money get saved => Money.sum(entries.map((e) => e.amount));

  Money get remaining {
    final value = target - saved;
    return value.isNegative ? Money.zero : value;
  }

  /// 0..1 (clamped).
  double get progress => saved.ratioTo(target).clamp(0, 1).toDouble();

  bool get isReached => target.isPositive && saved >= target;

  /// Amount to save per month to reach the target by [deadline], or `null`
  /// without a deadline or when already reached.
  Money? monthlyNeeded(DateTime now) {
    final end = deadline;
    if (end == null || isReached) {
      return null;
    }
    final months = (end.year - now.year) * 12 + end.month - now.month;
    final divisor = months < 1 ? 1 : months;
    return Money.minor((remaining.minorUnits / divisor).ceil());
  }

  SavingsGoal copyWith({
    String? name,
    Money? target,
    String? iconKey,
    int? colorValue,
    List<GoalEntry>? entries,
    DateTime? deadline,
    bool clearDeadline = false,
    String? linkedAccountId,
    bool clearLinkedAccount = false,
    bool? isArchived,
    DateTime? updatedAt,
  }) {
    return SavingsGoal(
      id: id,
      name: name ?? this.name,
      target: target ?? this.target,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      entries: entries ?? this.entries,
      deadline: clearDeadline ? null : deadline ?? this.deadline,
      linkedAccountId: clearLinkedAccount
          ? null
          : linkedAccountId ?? this.linkedAccountId,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    target,
    iconKey,
    colorValue,
    entries,
    deadline,
    linkedAccountId,
    isArchived,
    createdAt,
    updatedAt,
  ];
}
