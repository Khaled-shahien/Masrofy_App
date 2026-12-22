import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/text/localized_digits.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';

/// gen-l10n sorts undeclared placeholders alphabetically, which silently
/// swapped arguments ("page 4 of 1", report ranges ending before they start).
void main() {
  for (final code in ['ar', 'en']) {
    test('$code keeps values in the order the code passes them', () {
      final l10n = lookupAppLocalizations(Locale(code));

      void expectOrder(String text, String first, String second) {
        expect(text, contains(first));
        expect(text, contains(second));
        expect(text.indexOf(first), lessThan(text.indexOf(second)));
      }

      expectOrder(l10n.onboardingPageIndicator(1, 4), '1', '4');
      expectOrder(l10n.reportsDateRange('START', 'END'), 'START', 'END');
      expectOrder(l10n.insightCategoryUp('FOOD', 120), 'FOOD', '120');
      expectOrder(l10n.goalSavedOf('120', '700'), '120', '700');
    });
  }

  test('counts and percentages use the same digits as amounts', () {
    final ar = lookupAppLocalizations(const Locale('ar'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(ar.digits(ar.insightPaceUp(91)), contains('٩١٪'));
    expect(ar.digits(ar.billOverdueBy(58)), isNot(contains('58')));
    expect(en.digits(en.insightPaceUp(91)), contains('91%'));
  });
}
