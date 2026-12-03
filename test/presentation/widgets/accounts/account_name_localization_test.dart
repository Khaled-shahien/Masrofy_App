import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/domain/entities/account.dart';
import 'package:masrofy/domain/value_objects/money.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/widgets/accounts/account_visuals.dart';

final _date = DateTime(2026, 12, 3);

Account _account({required String name, String? presetId}) => Account(
  id: 'a1',
  name: name,
  kind: AccountKind.cash,
  presetId: presetId,
  openingBalance: Money.zero,
  colorValue: 0xFF2A9D8F,
  iconKey: 'payments',
  createdAt: _date,
  updatedAt: _date,
);

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ar = lookupAppLocalizations(const Locale('ar'));

  test('a preset name created in Arabic follows the app language', () {
    final cash = _account(name: 'كاش', presetId: 'cash');

    expect(localizedAccountName(en, cash), 'Cash');
    expect(localizedAccountName(ar, cash), 'كاش');
  });

  test('a preset name created in English follows the app language', () {
    final wallet = _account(name: 'Vodafone Cash', presetId: 'vodafone_cash');

    expect(localizedAccountName(ar, wallet), 'فودافون كاش');
    expect(localizedAccountName(en, wallet), 'Vodafone Cash');
  });

  test('a name the user typed is never translated', () {
    final renamed = _account(name: 'محفظة البيت', presetId: 'cash');

    expect(localizedAccountName(en, renamed), 'محفظة البيت');
  });

  test('accounts without a preset keep their name', () {
    final custom = _account(name: 'Cash');

    expect(localizedAccountName(ar, custom), 'Cash');
  });
}
