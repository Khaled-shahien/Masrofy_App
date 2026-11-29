import '../../domain/entities/budget.dart';
import '../../domain/entities/budget_period.dart';
import '../../domain/value_objects/money.dart';
import 'money_json.dart';

/// Serializable local storage representation of a monthly budget.
class BudgetModel {
  const BudgetModel({
    required this.id,
    required this.categoryId,
    required this.amount,
    required this.month,
    required this.year,
    required this.createdAt,
    required this.updatedAt,
    this.note,
    this.isArchived = false,
    this.cadence = BudgetCadence.monthly,
    this.startDate,
    this.endDate,
  });

  final String id;
  final String categoryId;
  final Money amount;
  final int month;
  final int year;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? note;
  final bool isArchived;
  final BudgetCadence cadence;
  final DateTime? startDate;
  final DateTime? endDate;

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    final month = _requiredInt(json, 'month');
    if (month < 1 || month > 12) {
      throw const FormatException('Budget month must be between 1 and 12.');
    }

    // Budgets written before weekly/custom periods have no cadence.
    final cadenceName = json['cadence'];
    final cadence = cadenceName == null
        ? BudgetCadence.monthly
        : BudgetCadence.values.firstWhere(
            (value) => value.name == cadenceName,
            orElse: () =>
                throw const FormatException('Unknown budget cadence.'),
          );
    final startDate = _optionalDay(json['startDate'], 'startDate');
    final endDate = _optionalDay(json['endDate'], 'endDate');
    if (cadence != BudgetCadence.monthly && startDate == null) {
      throw const FormatException('Budget start date is required.');
    }
    if (cadence == BudgetCadence.custom &&
        (endDate == null || endDate.isBefore(startDate!))) {
      throw const FormatException('Invalid custom budget range.');
    }

    return BudgetModel(
      cadence: cadence,
      startDate: cadence == BudgetCadence.monthly ? null : startDate,
      endDate: cadence == BudgetCadence.custom ? endDate : null,
      id: _requiredString(json, 'id'),
      categoryId: _requiredString(json, 'categoryId'),
      amount: readMoney(json, 'amount'),
      month: month,
      year: _requiredInt(json, 'year'),
      note: json['note'] as String?,
      isArchived: json['isArchived'] as bool? ?? false,
      createdAt: _requiredDate(json['createdAt'], 'createdAt'),
      updatedAt: _requiredDate(json['updatedAt'], 'updatedAt'),
    );
  }

  factory BudgetModel.fromDomain(Budget budget) {
    return BudgetModel(
      id: budget.id,
      categoryId: budget.categoryId,
      amount: budget.amount,
      month: budget.period.month,
      year: budget.period.year,
      note: budget.note,
      isArchived: budget.isArchived,
      cadence: budget.cadence,
      startDate: budget.startDate,
      endDate: budget.endDate,
      createdAt: budget.createdAt,
      updatedAt: budget.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'categoryId': categoryId,
      'amountMinor': amount.minorUnits,
      'month': month,
      'year': year,
      'note': note,
      'isArchived': isArchived,
      // Monthly records keep their original shape.
      if (cadence != BudgetCadence.monthly) 'cadence': cadence.name,
      if (startDate != null) 'startDate': _dayString(startDate!),
      if (endDate != null) 'endDate': _dayString(endDate!),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  Budget toDomain() {
    return Budget(
      id: id,
      categoryId: categoryId,
      amount: amount,
      period: BudgetPeriod(year: year, month: month),
      note: note,
      isArchived: isArchived,
      cadence: cadence,
      startDate: startDate,
      endDate: endDate,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

String _dayString(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// Reads a `yyyy-mm-dd` calendar day as local midnight.
DateTime? _optionalDay(Object? value, String fieldName) {
  if (value == null) {
    return null;
  }
  if (value is! String) {
    throw FormatException('Invalid $fieldName.');
  }
  final parsed = DateTime.tryParse(value);
  if (parsed == null) {
    throw FormatException('Invalid $fieldName.');
  }
  return DateTime(parsed.year, parsed.month, parsed.day);
}

DateTime _requiredDate(Object? value, String fieldName) {
  if (value is! String) {
    throw FormatException('Invalid or missing $fieldName.');
  }
  final parsed = DateTime.tryParse(value);
  if (parsed == null) {
    throw FormatException('Invalid or missing $fieldName.');
  }
  return parsed;
}

int _requiredInt(Map<String, dynamic> json, String fieldName) {
  final value = json[fieldName];
  if (value is int) {
    return value;
  }
  throw FormatException('Invalid or missing $fieldName.');
}

String _requiredString(Map<String, dynamic> json, String fieldName) {
  final value = json[fieldName];
  if (value is String && value.isNotEmpty) {
    return value;
  }
  throw FormatException('Invalid or missing $fieldName.');
}
