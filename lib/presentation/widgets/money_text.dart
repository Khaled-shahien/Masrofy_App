import 'package:flutter/widgets.dart';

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
