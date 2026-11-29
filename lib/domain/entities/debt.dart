import 'package:equatable/equatable.dart';

import '../value_objects/money.dart';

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

/// Money lent to or borrowed from one person. Never income or expense
/// (PHASE_02_PRODUCT_STRATEGY accounting rules).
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
  });

  final String id;
  final String personName;
  final DebtDirection direction;
  final List<DebtEntry> entries;
  final DateTime? dueDate;
  final String? note;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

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

  bool get isSettled => principal.isPositive && remaining.isZero;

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
  ];
}
