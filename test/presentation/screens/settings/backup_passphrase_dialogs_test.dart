import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/screens/settings/backup_passphrase_dialogs.dart';

void main() {
  Future<void> pumpLauncher(
    WidgetTester tester,
    Future<Object?> Function(BuildContext context) open,
    void Function(Object? result) onResult,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => onResult(await open(context)),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('requires a long, confirmed password to encrypt', (
    tester,
  ) async {
    Object? result;
    await pumpLauncher(tester, showBackupProtectDialog, (r) => result = r);

    await tester.enterText(
      find.byKey(const ValueKey('backup-passphrase-field')),
      'short',
    );
    await tester.tap(find.byKey(const ValueKey('backup-encrypt-button')));
    await tester.pumpAndSettle();
    expect(find.text('At least 8 characters'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('backup-passphrase-field')),
      'long enough',
    );
    await tester.enterText(
      find.byKey(const ValueKey('backup-passphrase-confirm-field')),
      'long enougH',
    );
    await tester.tap(find.byKey(const ValueKey('backup-encrypt-button')));
    await tester.pumpAndSettle();
    expect(find.text('Passwords don’t match'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('backup-passphrase-confirm-field')),
      'long enough',
    );
    await tester.tap(find.byKey(const ValueKey('backup-encrypt-button')));
    await tester.pumpAndSettle();
    expect(result, isA<EncryptBackup>());
    expect((result! as EncryptBackup).passphrase, 'long enough');
  });

  testWidgets('a plain backup still needs the unencrypted warning', (
    tester,
  ) async {
    Object? result = 'untouched';
    await pumpLauncher(tester, showBackupProtectDialog, (r) => result = r);

    await tester.tap(find.byKey(const ValueKey('backup-save-plain-button')));
    await tester.pumpAndSettle();
    expect(find.text('Keep your backup safe'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('backup-export-continue')));
    await tester.pumpAndSettle();

    expect(result, isA<PlainBackup>());
  });

  testWidgets('the restore prompt explains a failed attempt', (tester) async {
    Object? result;
    await pumpLauncher(
      tester,
      (context) =>
          showBackupPassphrasePrompt(context, previousAttemptFailed: true),
      (r) => result = r,
    );
    expect(
      find.text('Wrong password, or the file was changed'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey('backup-restore-passphrase-field')),
      'try again',
    );
    await tester.tap(
      find.byKey(const ValueKey('backup-restore-passphrase-button')),
    );
    await tester.pumpAndSettle();
    expect(result, 'try again');
  });
}
