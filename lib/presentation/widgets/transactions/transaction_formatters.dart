import 'package:intl/intl.dart';

import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/entities/transaction_type.dart';
import '../../../domain/value_objects/money.dart';

const maskedAmountText = '••••';

/// Formats [value] as currency, showing piasters only when the amount has
/// a fractional part (DECISIONS D-013): `1,200 ج.م`, `12.50 ج.م`.
String formatMoney(
  Money value, {
  String localeName = 'ar',
  String currencySymbol = 'ج.م',
  bool obscure = false,
}) {
  if (obscure) {
    return maskedAmountText;
  }
  return _currencyFormat(
    _intlLocale(localeName),
    currencySymbol,
    value.hasFraction ? 2 : 0,
  ).format(value.major);
}

// NumberFormat/DateFormat construction parses locale data; formatting runs
// for every list tile on every rebuild, so instances are cached (AUDIT M-8).
final _currencyFormats = <String, NumberFormat>{};
final _dayFormats = <String, DateFormat>{};
final _shortDateFormats = <String, DateFormat>{};

NumberFormat _currencyFormat(String locale, String symbol, int decimals) {
  return _currencyFormats.putIfAbsent(
    '$locale|$symbol|$decimals',
    () => NumberFormat.currency(
      locale: locale,
      symbol: symbol,
      decimalDigits: decimals,
    ),
  );
}

String formatTransactionAmount(
  FinancialTransaction transaction, {
  String localeName = 'ar',
  String currencySymbol = 'ج.م',
  bool obscure = false,
}) {
  final sign = transaction.type == TransactionType.expense ? '-' : '+';
  final amount = formatMoney(
    transaction.amount,
    localeName: localeName,
    currencySymbol: currencySymbol,
    obscure: obscure,
  );
  return '$sign $amount';
}

String formatDay(DateTime date, {String localeName = 'ar'}) {
  final locale = _intlLocale(localeName);
  return _dayFormats
      .putIfAbsent(locale, () => DateFormat.yMMMMEEEEd(locale))
      .format(date);
}

String formatShortDate(DateTime date, {String localeName = 'ar'}) {
  final locale = _intlLocale(localeName);
  return _shortDateFormats
      .putIfAbsent(locale, () => DateFormat.MMMd(locale))
      .format(date);
}

bool isSameDay(DateTime left, DateTime right) {
  return left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;
}

bool isSameMonth(DateTime left, DateTime right) {
  return left.year == right.year && left.month == right.month;
}

bool isInCurrentWeek(DateTime date, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final weekStart = today.subtract(Duration(days: today.weekday - 1));
  final nextWeek = weekStart.add(const Duration(days: 7));
  final value = DateTime(date.year, date.month, date.day);
  return !value.isBefore(weekStart) && value.isBefore(nextWeek);
}

String _intlLocale(String localeName) {
  return switch (localeName) {
    'en' => 'en_US',
    _ => 'ar_EG',
  };
}
