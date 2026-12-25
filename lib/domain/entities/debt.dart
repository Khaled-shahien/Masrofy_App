import 'package:equatable/equatable.dart';

import '../value_objects/money.dart';
import 'recurring_payment.dart';

/// Who owes whom.
enum DebtDirection {
  /// The user lent money; the person owes the user.
  owedToMe,

  /// The user borrowed money; the user owes the person.
  iOwe,
}

/// An entry in a debt's history.
enum DebtEntryKind {
  /// Money lent or borrowed (increases what is owed).
  principal,

  /// Money paid back (decreases what is owed).
  repayment,
}

/// One principal or repayment event. When [accountId] is set, the money
/// moved through that account; otherwise only the debt record changes.
class DebtEntry extends Equatable {
  const DebtEntry({
    required this.id,
    required this.kind,
    required this.amount,
    required this.date,
    this.accountId,
    this.note,
  });

  final String id;
  final DebtEntryKind kind;

  /// Always positive.
  final Money amount;
  final DateTime date;
  final String? accountId;
  final String? note;

  @override
  List<Object?> get props => [id, kind, amount, date, accountId, note];
}

/// The terms of a money circle (جمعية): everyone pays the same amount each
/// turn, and each turn one member collects the whole pot.
///
/// The circle holds the user's money until their turn, and the user owes it
/// money afterwards, so it is kept as a [Debt] with terms: a payment is
/// principal, collecting the pot is the repayment (DECISIONS D-050).
class MoneyCircle extends Equatable {
  const MoneyCircle({
    required this.installment,
    required this.turnCount,
    required this.myTurn,
    required this.startDate,
    this.frequency = RecurrenceFrequency.monthly,
  });

  static const minTurns = 2;
  static const maxTurns = 60;

  /// What the user pays each turn.
  final Money installment;
  final int turnCount;

  /// The turn in which the user collects, from 1 to [turnCount].
  final int myTurn;

  /// Due date of the first turn.
  final DateTime startDate;

  /// Weekly or monthly.
  final RecurrenceFrequency frequency;

  Money get payout => Money.minor(installment.minorUnits * turnCount);

  bool get isWellFormed =>
      installment.isPositive &&
      turnCount >= minTurns &&
      turnCount <= maxTurns &&
      myTurn >= 1 &&
      myTurn <= turnCount;

  MoneyCircle copyWith({int? myTurn}) => MoneyCircle(
    installment: installment,
    turnCount: turnCount,
    myTurn: myTurn ?? this.myTurn,
    startDate: startDate,
    frequency: frequency,
  );

  @override
  List<Object?> get props => [
    installment,
    turnCount,
    myTurn,
    startDate,
    frequency,
  ];
}

/// Money lent to or borrowed from one person, or held in a money circle.
/// Never income or expense (PHASE_02_PRODUCT_STRATEGY accounting rules).
class Debt extends Equatable {
  const Debt({
    required this.id,
    required this.personName,
    required this.direction,
    required this.entries,
    required this.createdAt,
    required this.updatedAt,
    this.dueDate,
    this.note,
    this.isArchived = false,
    this.circle,
  });

  final String id;

  /// The person, or the name of the circle.
  final String personName;

  /// Always [DebtDirection.owedToMe] for a circle: paying it is lending.
  final DebtDirection direction;
  final List<DebtEntry> entries;
  final DateTime? dueDate;
  final String? note;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Set when this is a money circle.
  final MoneyCircle? circle;

  /// Turns of the circle already paid; payments are made in order.
  int get turnsPaid =>
      entries.where((e) => e.kind == DebtEntryKind.principal).length;

  /// Whether the circle's pot was collected.
  bool get isPayoutReceived =>
      entries.any((e) => e.kind == DebtEntryKind.repayment);

  Money get principal => Money.sum(
    entries
        .where((e) => e.kind == DebtEntryKind.principal)
        .map((e) => e.amount),
  );

  Money get repaid => Money.sum(
    entries
        .where((e) => e.kind == DebtEntryKind.repayment)
        .map((e) => e.amount),
  );

  /// What is still owed; never negative.
  Money get remaining {
    final value = principal - repaid;
    return value.isNegative ? Money.zero : value;
  }

  /// What others owe the user (positive) or the user owes them (negative).
  /// Only a circle changes sides: after the pot is collected, the rest of
  /// the turns is owed to it.
  Money get net {
    if (circle != null) {
      return principal - repaid;
    }
    return direction == DebtDirection.owedToMe ? remaining : -remaining;
  }

  bool get isSettled {
    final circle = this.circle;
    return circle == null
        ? principal.isPositive && remaining.isZero
        : turnsPaid >= circle.turnCount && isPayoutReceived;
  }

  /// Signed effect of [entry] on its account's balance.
  Money accountEffectOf(DebtEntry entry) {
    final moneyLeavesAccount = switch ((direction, entry.kind)) {
      (DebtDirection.owedToMe, DebtEntryKind.principal) => true,
      (DebtDirection.owedToMe, DebtEntryKind.repayment) => false,
      (DebtDirection.iOwe, DebtEntryKind.principal) => false,
      (DebtDirection.iOwe, DebtEntryKind.repayment) => true,
    };
    return moneyLeavesAccount ? -entry.amount : entry.amount;
  }

  Debt copyWith({
    String? personName,
    DebtDirection? direction,
    List<DebtEntry>? entries,
    DateTime? dueDate,
    bool clearDueDate = false,
    String? note,
    bool clearNote = false,
    bool? isArchived,
    DateTime? updatedAt,
    MoneyCircle? circle,
  }) {
    return Debt(
      id: id,
      personName: personName ?? this.personName,
      direction: direction ?? this.direction,
      entries: entries ?? this.entries,
      dueDate: clearDueDate ? null : dueDate ?? this.dueDate,
      note: clearNote ? null : note ?? this.note,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      circle: circle ?? this.circle,
    );
  }

  @override
  List<Object?> get props => [
    id,
    personName,
    direction,
    entries,
    dueDate,
    note,
    isArchived,
    createdAt,
    updatedAt,
    circle,
  ];
}
