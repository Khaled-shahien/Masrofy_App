import 'package:equatable/equatable.dart';

import '../value_objects/money.dart';

/// Money movements that change balances but are never income or expense
/// (DECISIONS D-028).
enum MovementKind {
  /// Between two of the user's own accounts.
  transfer,

  /// A recorded correction to match the real balance.
  adjustment,
}

/// Moves [amount] out of [fromAccountId] and into [toAccountId].
///
/// A transfer has both sides. An adjustment has exactly one: `to` increases
/// the balance, `from` decreases it.
class AccountMovement extends Equatable {
  const AccountMovement({
    required this.id,
    required this.kind,
    required this.amount,
    required this.date,
    required this.createdAt,
    required this.updatedAt,
    this.fromAccountId,
    this.toAccountId,
    this.note,
  });

  final String id;
  final MovementKind kind;

  /// Always positive.
  final Money amount;
  final String? fromAccountId;
  final String? toAccountId;
  final DateTime date;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Whether the record satisfies the kind's shape.
  bool get isWellFormed {
    if (!amount.isPositive) {
      return false;
    }
    return switch (kind) {
      MovementKind.transfer =>
        fromAccountId != null &&
            toAccountId != null &&
            fromAccountId != toAccountId,
      MovementKind.adjustment =>
        (fromAccountId == null) != (toAccountId == null),
    };
  }

  /// Signed effect on [accountId]'s balance.
  Money effectOn(String accountId) {
    var effect = Money.zero;
    if (toAccountId == accountId) {
      effect += amount;
    }
    if (fromAccountId == accountId) {
      effect -= amount;
    }
    return effect;
  }

  @override
  List<Object?> get props => [
    id,
    kind,
    amount,
    fromAccountId,
    toAccountId,
    date,
    note,
    createdAt,
    updatedAt,
  ];
}
