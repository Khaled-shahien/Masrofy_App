import 'package:intl/intl.dart';

import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/value_objects/money.dart';

const maskedAmountText = '••••';
const _rightToLeftMark = '\u200F';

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
final _compactFormats = <String, NumberFormat>{};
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

/// Short number for chart axes: `1.5K`, `١٫٥ ألف`.
String formatCompactNumber(double value, {String localeName = 'ar'}) {
  final locale = _intlLocale(localeName);
  return _compactFormats
      .putIfAbsent(locale, () => NumberFormat.compact(locale: locale))
      .format(value);
}

/// The balance effect of [transaction], always signed: `-1,200 ج.م`.
String formatTransactionAmount(
  FinancialTransaction transaction, {
  String localeName = 'ar',
  String currencySymbol = 'ج.م',
  bool obscure = false,
}) => formatSignedMoney(
  transaction.balanceEffect,
  localeName: localeName,
  currencySymbol: currencySymbol,
  obscure: obscure,
);

/// [value] with its sign shown even when positive.
String formatSignedMoney(
  Money value, {
  String localeName = 'ar',
  String currencySymbol = 'ج.م',
  bool obscure = false,
}) {
  final sign = value.isNegative ? '-' : '+';
  final amount = formatMoney(
    value.abs(),
    localeName: localeName,
    currencySymbol: currencySymbol,
    obscure: obscure,
  );
  // Arabic amounts open with a right-to-left mark. Put the sign after it,
  // as intl does for negative totals, so both read the same way.
  return amount.startsWith(_rightToLeftMark)
      ? '$_rightToLeftMark$sign${amount.substring(1)}'
      : '$sign$amount';
}

String formatDay(DateTime date, {String localeName = 'ar'}) {
  final locale = _intlLocale(localeName);
  return _dayFormats
      .putIfAbsent(locale, () => DateFormat.yMMMMEEEEd(locale))
      .format(date);
}

/// Whether [date] is on an earlier calendar day than now. Something due
/// today is not overdue yet, whatever the time.
bool isBeforeToday(DateTime date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  return date.isBefore(DateTime(today.year, today.month, today.day));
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

String _intlLocale(String localeName) {
  return switch (localeName) {
    'en' => 'en_US',
    _ => 'ar_EG',
  };
}
