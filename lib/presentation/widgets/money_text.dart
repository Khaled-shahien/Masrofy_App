import 'package:flutter/widgets.dart';

import '../../core/theme/app_design_tokens.dart';
import '../../domain/value_objects/money.dart';
import '../../l10n/generated/app_localizations.dart';
import 'privacy/financial_privacy.dart';
import 'transactions/transaction_formatters.dart';

/// Formats [value] in the app locale, honoring "hide amounts".
String formatMoneyIn(BuildContext context, Money value) {
  final l10n = AppLocalizations.of(context);
  return formatMoney(
    value,
    localeName: l10n.localeName,
    currencySymbol: l10n.currencySymbol,
    obscure: financialAmountsObscured(context),
  );
}

/// Amount text with tabular figures; always left-to-right so the minus sign
/// and digits never reorder in Arabic layouts.
class MoneyText extends StatelessWidget {
  const MoneyText(this.value, {this.style, this.textAlign, super.key});

  final Money value;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return Text(
      formatMoneyIn(context, value),
      textDirection: TextDirection.ltr,
      textAlign: textAlign,
      style: (style ?? const TextStyle()).copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// [MoneyText] that counts to a new value when it changes.
///
/// Shows the first value at once; only a change moves. Static when amounts
/// are hidden or the system asks for reduced motion, and screen readers
/// always get the final value.
class AnimatedMoneyText extends StatelessWidget {
  const AnimatedMoneyText(this.value, {this.style, super.key});

  final Money value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context) ||
        financialAmountsObscured(context)) {
      return MoneyText(value, style: style);
    }
    return Semantics(
      label: formatMoneyIn(context, value),
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value.minorUnits.toDouble()),
        duration: AppDurations.emphasized,
        curve: AppCurves.emphasized,
        builder: (context, minor, _) {
          final rounded = minor.round();
          return MoneyText(
            rounded == value.minorUnits
                ? value
                // Whole pounds on the way unless the target has piasters, so
                // the text does not flicker between two widths.
                : Money.minor(
                    value.hasFraction ? rounded : rounded ~/ 100 * 100,
                  ),
            style: style,
          );
        },
      ),
    );
  }
}
