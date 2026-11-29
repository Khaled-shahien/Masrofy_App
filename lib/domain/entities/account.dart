import 'package:equatable/equatable.dart';

import '../value_objects/money.dart';

/// Where money is held. Drives grouping, icons and how balances are read.
enum AccountKind {
  /// Physical cash.
  cash,

  /// A telecom or bank mobile wallet (Vodafone Cash, e& Cash, ...).
  mobileWallet,

  /// A bank current account, including InstaPay-linked accounts.
  bank,

  /// A debit or prepaid card (e.g. Meeza prepaid).
  debitCard,

  /// A credit card: its balance is normally negative (money owed).
  creditCard,

  /// A savings account or certificate.
  savings,

  /// Anything else.
  other;

  /// Whether a negative balance means debt rather than an overdraft.
  bool get isLiability => this == AccountKind.creditCard;
}

/// Stable IDs for the three wallets of storage schema ≤ 4 (DECISIONS D-026).
abstract final class LegacyAccountIds {
  static const cash = 'acc_cash';
  static const instaPay = 'acc_instapay';
  static const vodafoneCash = 'acc_vodafone_cash';
}

/// A place where the user keeps money.
class Account extends Equatable {
  const Account({
    required this.id,
    required this.name,
    required this.kind,
    required this.openingBalance,
    required this.colorValue,
    required this.iconKey,
    required this.createdAt,
    required this.updatedAt,
    this.presetId,
    this.creditLimit,
    this.sortOrder = 0,
    this.isArchived = false,
    this.includeInTotal = true,
    this.note,
  });

  final String id;
  final String name;
  final AccountKind kind;

  /// Recognizable provider preset, e.g. `vodafone_cash`; display only.
  final String? presetId;

  /// Balance before the first recorded activity. May be negative for cards.
  final Money openingBalance;

  /// Credit limit for [AccountKind.creditCard] accounts.
  final Money? creditLimit;
  final int colorValue;
  final String iconKey;
  final int sortOrder;
  final bool isArchived;

  /// Whether the balance is part of the "total balance" on the dashboard.
  final bool includeInTotal;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  Account copyWith({
    String? name,
    AccountKind? kind,
    String? presetId,
    bool clearPresetId = false,
    Money? openingBalance,
    Money? creditLimit,
    bool clearCreditLimit = false,
    int? colorValue,
    String? iconKey,
    int? sortOrder,
    bool? isArchived,
    bool? includeInTotal,
    String? note,
    bool clearNote = false,
    DateTime? updatedAt,
  }) {
    return Account(
      id: id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      presetId: clearPresetId ? null : presetId ?? this.presetId,
      openingBalance: openingBalance ?? this.openingBalance,
      creditLimit: clearCreditLimit ? null : creditLimit ?? this.creditLimit,
      colorValue: colorValue ?? this.colorValue,
      iconKey: iconKey ?? this.iconKey,
      sortOrder: sortOrder ?? this.sortOrder,
      isArchived: isArchived ?? this.isArchived,
      includeInTotal: includeInTotal ?? this.includeInTotal,
      note: clearNote ? null : note ?? this.note,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    kind,
    presetId,
    openingBalance,
    creditLimit,
    colorValue,
    iconKey,
    sortOrder,
    isArchived,
    includeInTotal,
    note,
    createdAt,
    updatedAt,
  ];
}
