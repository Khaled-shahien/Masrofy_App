import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/screens/accounts/account_editor_sheet.dart';

import '../../../support/accounts_test_support.dart';

void main() {
  testWidgets('asks for a credit limit only for credit cards', (tester) async {
    tester.view
      ..physicalSize = const Size(500, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      withTestAccounts(
        const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: AccountEditorSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final limit = find.byKey(const ValueKey('account-limit-field'));
    final kind = find.byKey(const ValueKey('account-kind-field'));
    expect(limit, findsNothing);

    await tester.tap(kind);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Credit card').last);
    await tester.pumpAndSettle();
    expect(limit, findsOneWidget);
  });
}
