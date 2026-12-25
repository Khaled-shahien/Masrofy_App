import '../../domain/entities/account.dart';
import '../../domain/entities/account_movement.dart';
import '../../domain/entities/debt.dart';
import '../../domain/entities/recurring_payment.dart';
import '../../domain/entities/savings_goal.dart';
import '../../domain/entities/transaction_type.dart';
import '../../domain/value_objects/money.dart';
import '../datasources/record_store/record_codec.dart';

/// Storage codecs for schema v5 feature records (PHASE_03_DATABASE_PLAN).
/// Decoders are strict: anything malformed throws [FormatException] so the
/// migration manager can quarantine it instead of showing wrong numbers.
abstract final class FeatureRecordCodecs {
  static final account = RecordCodec<Account>(
    idOf: (record) => record.id,
    toJson: accountToJson,
    fromJson: accountFromJson,
  );

  static final movement = RecordCodec<AccountMovement>(
    idOf: (record) => record.id,
    toJson: movementToJson,
    fromJson: movementFromJson,
  );

  static final debt = RecordCodec<Debt>(
    idOf: (record) => record.id,
    toJson: debtToJson,
    fromJson: debtFromJson,
  );

  static final goal = RecordCodec<SavingsGoal>(
    idOf: (record) => record.id,
    toJson: goalToJson,
    fromJson: goalFromJson,
  );

  static final recurring = RecordCodec<RecurringPayment>(
    idOf: (record) => record.id,
    toJson: recurringToJson,
    fromJson: recurringFromJson,
  );
}

// ---------------------------------------------------------------- accounts

Map<String, dynamic> accountToJson(Account account) => <String, dynamic>{
  'id': account.id,
  'name': account.name,
  'kind': account.kind.name,
  'presetId': account.presetId,
  'openingBalanceMinor': account.openingBalance.minorUnits,
  'creditLimitMinor': account.creditLimit?.minorUnits,
  'colorValue': account.colorValue,
  'iconKey': account.iconKey,
  'sortOrder': account.sortOrder,
  'isArchived': account.isArchived,
  'includeInTotal': account.includeInTotal,
  'note': account.note,
  'createdAt': account.createdAt.toIso8601String(),
  'updatedAt': account.updatedAt.toIso8601String(),
};

Account accountFromJson(Map<String, dynamic> json) => Account(
  id: _string(json, 'id'),
  name: _string(json, 'name'),
  kind: _enum(AccountKind.values, json['kind'], 'kind'),
  presetId: _optionalString(json, 'presetId'),
  openingBalance: _money(json, 'openingBalanceMinor'),
  creditLimit: _optionalMoney(json, 'creditLimitMinor'),
  colorValue: _int(json, 'colorValue'),
  iconKey: _string(json, 'iconKey'),
  sortOrder: _optionalInt(json, 'sortOrder') ?? 0,
  isArchived: _bool(json, 'isArchived', fallback: false),
  includeInTotal: _bool(json, 'includeInTotal', fallback: true),
  note: _optionalString(json, 'note'),
  createdAt: _date(json, 'createdAt'),
  updatedAt: _date(json, 'updatedAt'),
);

// --------------------------------------------------------------- movements

Map<String, dynamic> movementToJson(AccountMovement movement) =>
    <String, dynamic>{
      'id': movement.id,
      'kind': movement.kind.name,
      'amountMinor': movement.amount.minorUnits,
      'fromAccountId': movement.fromAccountId,
      'toAccountId': movement.toAccountId,
      'date': movement.date.toIso8601String(),
      'note': movement.note,
      'createdAt': movement.createdAt.toIso8601String(),
      'updatedAt': movement.updatedAt.toIso8601String(),
    };

AccountMovement movementFromJson(Map<String, dynamic> json) {
  final movement = AccountMovement(
    id: _string(json, 'id'),
    kind: _enum(MovementKind.values, json['kind'], 'kind'),
    amount: _money(json, 'amountMinor'),
    fromAccountId: _optionalString(json, 'fromAccountId'),
    toAccountId: _optionalString(json, 'toAccountId'),
    date: _date(json, 'date'),
    note: _optionalString(json, 'note'),
    createdAt: _date(json, 'createdAt'),
    updatedAt: _date(json, 'updatedAt'),
  );
  if (!movement.isWellFormed) {
    throw const FormatException('Malformed account movement.');
  }
  return movement;
}

// ------------------------------------------------------------------- debts

Map<String, dynamic> debtToJson(Debt debt) => <String, dynamic>{
  'id': debt.id,
  'personName': debt.personName,
  'direction': debt.direction.name,
  'dueDate': debt.dueDate?.toIso8601String(),
  'note': debt.note,
  'isArchived': debt.isArchived,
  'createdAt': debt.createdAt.toIso8601String(),
  'updatedAt': debt.updatedAt.toIso8601String(),
  'entries': [
    for (final entry in debt.entries)
      <String, dynamic>{
        'id': entry.id,
        'kind': entry.kind.name,
        'amountMinor': entry.amount.minorUnits,
        'date': entry.date.toIso8601String(),
        'accountId': entry.accountId,
        'note': entry.note,
      },
  ],
  // Written only for a circle, so other debts look as they always did.
  if (debt.circle case final circle?)
    'circle': <String, dynamic>{
      'installmentMinor': circle.installment.minorUnits,
      'turnCount': circle.turnCount,
      'myTurn': circle.myTurn,
      'startDate': circle.startDate.toIso8601String(),
      'frequency': circle.frequency.name,
    },
};

MoneyCircle? _circleFromJson(Object? json) {
  if (json == null) {
    return null;
  }
  if (json is! Map) {
    throw const FormatException('Invalid circle.');
  }
  final map = Map<String, dynamic>.from(json);
  final circle = MoneyCircle(
    installment: _money(map, 'installmentMinor'),
    turnCount: _int(map, 'turnCount'),
    myTurn: _int(map, 'myTurn'),
    startDate: _date(map, 'startDate'),
    frequency: _enum(
      RecurrenceFrequency.values,
      map['frequency'],
      'frequency',
    ),
  );
  if (!circle.isWellFormed) {
    throw const FormatException('Invalid circle.');
  }
  return circle;
}

Debt debtFromJson(Map<String, dynamic> json) => Debt(
  id: _string(json, 'id'),
  personName: _string(json, 'personName'),
  direction: _enum(DebtDirection.values, json['direction'], 'direction'),
  circle: _circleFromJson(json['circle']),
  dueDate: _optionalDate(json, 'dueDate'),
  note: _optionalString(json, 'note'),
  isArchived: _bool(json, 'isArchived', fallback: false),
  createdAt: _date(json, 'createdAt'),
  updatedAt: _date(json, 'updatedAt'),
  entries: List.unmodifiable(
    _list(json, 'entries').map((entry) {
      final amount = _money(entry, 'amountMinor');
      if (!amount.isPositive) {
        throw const FormatException('Debt entry amount must be positive.');
      }
      return DebtEntry(
        id: _string(entry, 'id'),
        kind: _enum(DebtEntryKind.values, entry['kind'], 'kind'),
        amount: amount,
        date: _date(entry, 'date'),
        accountId: _optionalString(entry, 'accountId'),
        note: _optionalString(entry, 'note'),
      );
    }),
  ),
);

// ------------------------------------------------------------------- goals

Map<String, dynamic> goalToJson(SavingsGoal goal) => <String, dynamic>{
  'id': goal.id,
  'name': goal.name,
  'targetMinor': goal.target.minorUnits,
  'iconKey': goal.iconKey,
  'colorValue': goal.colorValue,
  'deadline': goal.deadline?.toIso8601String(),
  'linkedAccountId': goal.linkedAccountId,
  'isArchived': goal.isArchived,
  'createdAt': goal.createdAt.toIso8601String(),
  'updatedAt': goal.updatedAt.toIso8601String(),
  'entries': [
    for (final entry in goal.entries)
      <String, dynamic>{
        'id': entry.id,
        'amountMinor': entry.amount.minorUnits,
        'date': entry.date.toIso8601String(),
        'note': entry.note,
      },
  ],
};

SavingsGoal goalFromJson(Map<String, dynamic> json) {
  final target = _money(json, 'targetMinor');
  if (!target.isPositive) {
    throw const FormatException('Goal target must be positive.');
  }
  return SavingsGoal(
    id: _string(json, 'id'),
    name: _string(json, 'name'),
    target: target,
    iconKey: _string(json, 'iconKey'),
    colorValue: _int(json, 'colorValue'),
    deadline: _optionalDate(json, 'deadline'),
    linkedAccountId: _optionalString(json, 'linkedAccountId'),
    isArchived: _bool(json, 'isArchived', fallback: false),
    createdAt: _date(json, 'createdAt'),
    updatedAt: _date(json, 'updatedAt'),
    entries: List.unmodifiable(
      _list(json, 'entries').map(
        (entry) => GoalEntry(
          id: _string(entry, 'id'),
          amount: _money(entry, 'amountMinor'),
          date: _date(entry, 'date'),
          note: _optionalString(entry, 'note'),
        ),
      ),
    ),
  );
}

// --------------------------------------------------------------- recurring

Map<String, dynamic> recurringToJson(RecurringPayment rule) =>
    <String, dynamic>{
      'id': rule.id,
      'title': rule.title,
      'type': rule.type.name,
      'amountMinor': rule.amount.minorUnits,
      'isVariableAmount': rule.isVariableAmount,
      'categoryId': rule.categoryId,
      'accountId': rule.accountId,
      'frequency': rule.frequency.name,
      'interval': rule.interval,
      'startDate': rule.startDate.toIso8601String(),
      'endDate': rule.endDate?.toIso8601String(),
      'occurrenceLimit': rule.occurrenceLimit,
      'skippedDates': [
        for (final date in rule.skippedDates) date.toIso8601String(),
      ],
      'isPaused': rule.isPaused,
      'note': rule.note,
      'createdAt': rule.createdAt.toIso8601String(),
      'updatedAt': rule.updatedAt.toIso8601String(),
    };

RecurringPayment recurringFromJson(Map<String, dynamic> json) {
  final interval = _optionalInt(json, 'interval') ?? 1;
  final limit = _optionalInt(json, 'occurrenceLimit');
  if (interval < 1 || (limit != null && limit < 1)) {
    throw const FormatException('Invalid recurrence.');
  }
  final skipped = json['skippedDates'];
  if (skipped != null && skipped is! List) {
    throw const FormatException('Invalid skippedDates.');
  }
  return RecurringPayment(
    id: _string(json, 'id'),
    title: _string(json, 'title'),
    type: _enum(TransactionType.values, json['type'], 'type'),
    amount: _money(json, 'amountMinor'),
    isVariableAmount: _bool(json, 'isVariableAmount', fallback: false),
    categoryId: _string(json, 'categoryId'),
    accountId: _optionalString(json, 'accountId'),
    frequency: _enum(
      RecurrenceFrequency.values,
      json['frequency'],
      'frequency',
    ),
    interval: interval,
    startDate: _date(json, 'startDate'),
    endDate: _optionalDate(json, 'endDate'),
    occurrenceLimit: limit,
    skippedDates: List.unmodifiable([
      for (final value in (skipped as List?) ?? const <Object?>[])
        if (value is String && DateTime.tryParse(value) != null)
          DateTime.parse(value)
        else
          throw const FormatException('Invalid skipped date.'),
    ]),
    isPaused: _bool(json, 'isPaused', fallback: false),
    note: _optionalString(json, 'note'),
    createdAt: _date(json, 'createdAt'),
    updatedAt: _date(json, 'updatedAt'),
  );
}

// ----------------------------------------------------------------- helpers

String _string(Map<String, dynamic> json, String field) {
  final value = json[field];
  if (value is String && value.isNotEmpty) {
    return value;
  }
  throw FormatException('Invalid or missing $field.');
}

String? _optionalString(Map<String, dynamic> json, String field) {
  final value = json[field];
  if (value == null || value is String) {
    return value as String?;
  }
  throw FormatException('Invalid $field.');
}

int _int(Map<String, dynamic> json, String field) {
  final value = json[field];
  if (value is int) {
    return value;
  }
  throw FormatException('Invalid or missing $field.');
}

int? _optionalInt(Map<String, dynamic> json, String field) {
  final value = json[field];
  if (value == null || value is int) {
    return value as int?;
  }
  throw FormatException('Invalid $field.');
}

bool _bool(Map<String, dynamic> json, String field, {required bool fallback}) {
  final value = json[field];
  if (value == null) {
    return fallback;
  }
  if (value is bool) {
    return value;
  }
  throw FormatException('Invalid $field.');
}

Money _money(Map<String, dynamic> json, String field) =>
    Money.minor(_int(json, field));

Money? _optionalMoney(Map<String, dynamic> json, String field) {
  final value = _optionalInt(json, field);
  return value == null ? null : Money.minor(value);
}

DateTime _date(Map<String, dynamic> json, String field) {
  final value = _optionalDate(json, field);
  if (value == null) {
    throw FormatException('Invalid or missing $field.');
  }
  return value;
}

DateTime? _optionalDate(Map<String, dynamic> json, String field) {
  final value = json[field];
  if (value == null) {
    return null;
  }
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) {
      return parsed;
    }
  }
  throw FormatException('Invalid $field.');
}

T _enum<T extends Enum>(List<T> values, Object? name, String field) {
  for (final value in values) {
    if (value.name == name) {
      return value;
    }
  }
  throw FormatException('Invalid $field.');
}

List<Map<String, dynamic>> _list(Map<String, dynamic> json, String field) {
  final value = json[field] ?? const <Object?>[];
  if (value is! List) {
    throw FormatException('Invalid $field.');
  }
  return [
    for (final item in value)
      if (item is Map<String, dynamic>)
        item
      else if (item is Map)
        Map<String, dynamic>.from(item)
      else
        throw FormatException('Invalid item in $field.'),
  ];
}
