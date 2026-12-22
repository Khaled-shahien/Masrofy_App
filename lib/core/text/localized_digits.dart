import '../../l10n/generated/app_localizations.dart';

/// Shows counts and percentages in the same digits as amounts and dates.
///
/// gen-l10n writes numbers with Latin digits in Arabic, which put "52%" next
/// to "٢٬٨٩٠ ج.م" on one card.
extension LocalizedDigits on AppLocalizations {
  String digits(String text) {
    if (localeName != 'ar') {
      return text;
    }
    return text.replaceAllMapped(
      _latinDigitOrPercent,
      (match) => match[0] == '%'
          ? '٪'
          : String.fromCharCode(match[0]!.codeUnitAt(0) + _toArabicIndic),
    );
  }
}

final _latinDigitOrPercent = RegExp('[0-9%]');
const _toArabicIndic = 0x0660 - 0x30;
