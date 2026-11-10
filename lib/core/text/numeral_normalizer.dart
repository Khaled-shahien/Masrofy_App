/// Converts locale-specific numerals and separators to their ASCII forms.
///
/// Arabic keyboards (common in Egypt) emit Arabic-Indic digits (`٠`–`٩`,
/// U+0660–U+0669) and some emit Extended Arabic-Indic digits (`۰`–`۹`,
/// U+06F0–U+06F9). Dart's `int.parse`, `double.parse` and `RegExp(r'\d')`
/// only understand ASCII digits, so every numeric user input must pass
/// through [normalizeDigits] first.
library;

const _arabicIndicZero = 0x0660;
const _extendedArabicIndicZero = 0x06F0;
const _asciiZero = 0x30;

/// Arabic decimal separator `٫` (U+066B).
const arabicDecimalSeparator = '٫';

/// Arabic thousands separator `٬` (U+066C).
const arabicThousandsSeparator = '٬';

/// Replaces Arabic-Indic and Extended Arabic-Indic digits with ASCII digits.
/// All other characters are left unchanged.
String normalizeDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= _arabicIndicZero && rune <= _arabicIndicZero + 9) {
      buffer.writeCharCode(_asciiZero + rune - _arabicIndicZero);
    } else if (rune >= _extendedArabicIndicZero &&
        rune <= _extendedArabicIndicZero + 9) {
      buffer.writeCharCode(_asciiZero + rune - _extendedArabicIndicZero);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}
