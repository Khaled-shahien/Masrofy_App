import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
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
      expectOrder(l10n.reportsHighestCategory('FOOD', '120'), 'FOOD', '120');
      expectOrder(l10n.reportsComparisonExpenseChange('120', '7'), '120', '7');
    });
  }
}
