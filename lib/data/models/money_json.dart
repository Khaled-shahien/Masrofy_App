import '../../domain/value_objects/money.dart';

/// Reads a money field stored either as integer minor units
/// (`<field>Minor`, written since storage schema v4 / backup format v2) or as
/// a legacy floating-point pound value (`<field>`), which is rounded to the
/// nearest piaster. Throws [FormatException] for missing or invalid values.
Money readMoney(Map<String, dynamic> json, String field) {
  final minor = json['${field}Minor'];
  if (minor != null) {
    if (minor is int) {
      return Money.minor(minor);
    }
    throw FormatException('Invalid ${field}Minor.');
  }
  final legacy = json[field];
  if (legacy is num && legacy.isFinite) {
    return Money.fromMajor(legacy);
  }
  throw FormatException('Invalid or missing $field.');
}
