import '../../core/text/numeral_normalizer.dart';

/// An exact amount of Egyptian pounds stored as integer minor units
/// (piasters, 1 EGP = 100 piasters).
///
/// All money arithmetic in the app goes through this type so totals,
/// budgets and wallet balances never accumulate binary floating-point
/// error (DECISIONS D-002). It is an extension type: at runtime it is a
/// plain `int`, so it costs nothing and compares/hashes by value.
extension type const Money._(int minorUnits) implements Object {
  /// Creates an amount from piasters.
  const Money.minor(int minorUnits) : this._(minorUnits);

  /// Creates an amount from a whole or fractional pound value, rounded to the
  /// nearest piaster (half away from zero). Use only for literals and legacy
  /// `double` data; parse user input with [tryParse].
  factory Money.fromMajor(num pounds) {
    if (!pounds.isFinite) {
      throw ArgumentError.value(pounds, 'pounds', 'must be finite');
    }
    return Money._((pounds * minorPerMajor).round());
  }

  /// Number of minor units in one pound.
  static const minorPerMajor = 100;

  /// Zero pounds.
  static const zero = Money._(0);

  /// Smallest amount a user may enter: 0.01 EGP.
  static const minInput = Money._(1);

  /// Largest amount a user may enter: 999,999,999.99 EGP (DECISIONS D-017).
  static const maxInput = Money._(99999999999);

  /// The value in pounds, for display, charts and ratios only.
  double get major => minorUnits / minorPerMajor;

  bool get isZero => minorUnits == 0;
  bool get isPositive => minorUnits > 0;
  bool get isNegative => minorUnits < 0;

  /// Whether the amount has a non-zero piaster part.
  bool get hasFraction => minorUnits % minorPerMajor != 0;

  Money operator +(Money other) => Money._(minorUnits + other.minorUnits);
  Money operator -(Money other) => Money._(minorUnits - other.minorUnits);
  Money operator -() => Money._(-minorUnits);
  bool operator <(Money other) => minorUnits < other.minorUnits;
  bool operator <=(Money other) => minorUnits <= other.minorUnits;
  bool operator >(Money other) => minorUnits > other.minorUnits;
  bool operator >=(Money other) => minorUnits >= other.minorUnits;

  Money abs() => Money._(minorUnits.abs());

  int compareTo(Money other) => minorUnits.compareTo(other.minorUnits);

  /// `this / other` as a ratio, or 0 when [other] is zero.
  double ratioTo(Money other) =>
      other.isZero ? 0 : minorUnits / other.minorUnits;

  /// Exact decimal text without grouping, e.g. `1200`, `12.5`, `-0.05`.
  /// Suitable for pre-filling text fields; round-trips through [tryParse].
  String toInputString() {
    final sign = isNegative ? '-' : '';
    final absolute = minorUnits.abs();
    final whole = absolute ~/ minorPerMajor;
    final fraction = absolute % minorPerMajor;
    if (fraction == 0) {
      return '$sign$whole';
    }
    final digits = fraction.toString().padLeft(2, '0');
    final trimmed = digits.endsWith('0') ? digits.substring(0, 1) : digits;
    return '$sign$whole.$trimmed';
  }

  /// Exact decimal text with exactly two decimals and no grouping,
  /// e.g. `1200.00`, `-0.05`. Used in machine-readable exports.
  String toFixedString() {
    final sign = isNegative ? '-' : '';
    final absolute = minorUnits.abs();
    final whole = absolute ~/ minorPerMajor;
    final fraction = (absolute % minorPerMajor).toString().padLeft(2, '0');
    return '$sign$whole.$fraction';
  }

  /// Sums [amounts] exactly.
  static Money sum(Iterable<Money> amounts) {
    var total = 0;
    for (final amount in amounts) {
      total += amount.minorUnits;
    }
    return Money._(total);
  }

  /// Parses user-entered text into an amount, or returns `null` when the
  /// text is not a valid amount (DECISIONS D-017).
  ///
  /// Accepts ASCII, Arabic-Indic and Extended Arabic-Indic digits; `.` or
  /// `٫` as the decimal separator with at most two decimals; and `,`, `٬`,
  /// spaces or non-breaking spaces as thousands separators, only in valid
  /// groups of three (`1,500` is 1500, while `1,5` is rejected rather than
  /// read as 1.5). Leading `+` is allowed when [allowNegative] is false;
  /// `-` only when [allowNegative] is true.
  static Money? tryParse(String? input, {bool allowNegative = false}) {
    if (input == null) {
      return null;
    }
    var text = normalizeDigits(input.trim())
        .replaceAll(arabicDecimalSeparator, '.')
        .replaceAll(arabicThousandsSeparator, ',')
        .replaceAll(' ', ' ')
        .replaceAll(' ', ' ');
    if (text.isEmpty) {
      return null;
    }

    var negative = false;
    if (text.startsWith('-') || text.startsWith('−')) {
      if (!allowNegative) {
        return null;
      }
      negative = true;
      text = text.substring(1).trimLeft();
    } else if (text.startsWith('+')) {
      text = text.substring(1).trimLeft();
    }

    final match = _amountPattern.firstMatch(text);
    if (match == null) {
      return null;
    }
    final wholeText = (match.group(1) ?? '0').replaceAll(RegExp('[, ]'), '');
    final fractionText = (match.group(2) ?? match.group(3) ?? '').padRight(
      2,
      '0',
    );
    if (wholeText.length > 12) {
      return null;
    }
    final minor =
        int.parse(wholeText) * minorPerMajor + int.parse(fractionText);
    final value = Money._(negative ? -minor : minor);
    if (value.abs() > maxInput) {
      return null;
    }
    return value;
  }
}

/// Group 1: whole part, plain digits or digits grouped by 3 with `,` or a
/// space; group 2: up to two decimals (a trailing `.` is tolerated while
/// typing); group 3: a bare fraction such as `.5`.
final _amountPattern = RegExp(
  r'^(?:(\d{1,3}(?:[, ]\d{3})+|\d+)(?:\.(\d{0,2}))?|\.(\d{1,2}))$',
);
