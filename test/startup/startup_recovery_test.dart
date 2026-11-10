import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:masrofy/app/masrofy_bootstrap_app.dart';
import 'package:masrofy/core/storage/local_storage_bootstrap.dart';
import 'package:masrofy/core/storage/storage_key_store.dart';
import 'package:masrofy/core/storage/storage_schema.dart';

const _missingKey = StorageEncryptionException(
  StorageEncryptionFailureReason.missingKeyForExistingData,
  'missing key',
);

void main() {
  group('StorageEncryptionException.isUnrecoverable', () {
    test('is true only for missing or invalid keys', () {
      expect(_missingKey.isUnrecoverable, isTrue);
      expect(
        const StorageEncryptionException(
          StorageEncryptionFailureReason.invalidKey,
          'invalid',
        ).isUnrecoverable,
        isTrue,
      );
      expect(
        const StorageEncryptionException(
          StorageEncryptionFailureReason.unavailable,
          'unavailable',
        ).isUnrecoverable,
        isFalse,
      );
    });
  });

  group('LocalStorageBootstrap.resetLocalData', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('masrofy_reset');
      Hive.init(tempDir.path);
    });

    tearDown(() async {
      await Hive.close();
      await tempDir.delete(recursive: true);
    });

    test('deletes every known box and the encryption key', () async {
      final keyStore = InMemoryStorageKeyStore();
      await keyStore.saveEncryptionKey('key');
      for (final boxName in [
        StorageSchema.metadataBoxName,
        StorageSchema.transactionsBoxName,
        StorageSchema.legacyTransactionsBoxName,
      ]) {
        final box = await Hive.openBox<String>(boxName);
        await box.put('k', 'v');
      }

      await LocalStorageBootstrap.resetLocalData(keyStore: keyStore);

      for (final boxName in LocalStorageBootstrap.allBoxNames) {
        expect(await Hive.boxExists(boxName), isFalse, reason: boxName);
      }
      expect(await keyStore.readEncryptionKey(), isNull);
    });
  });

  testWidgets('ordinary startup failures offer retry only', (tester) async {
    await tester.pumpWidget(
      MasrofyBootstrapApp(
        locale: const Locale('en'),
        bootstrap: () async => throw StateError('boom'),
        appBuilder: (_) => const Placeholder(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Try again'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('startup-reset-local-data')),
      findsNothing,
    );
  });

  testWidgets(
    'unreadable encrypted data offers a confirmed reset and then starts',
    (tester) async {
      var resetCalls = 0;
      var keyMissing = true;

      await tester.pumpWidget(
        MasrofyBootstrapApp(
          locale: const Locale('en'),
          bootstrap: () async {
            if (keyMissing) {
              throw _missingKey;
            }
          },
          resetLocalData: () async {
            resetCalls++;
            keyMissing = false;
          },
          appBuilder: (_) => const Placeholder(key: ValueKey('app-ready')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('cannot be read'), findsOneWidget);

      // Cancelling the confirmation must not delete anything.
      await _tapResetButton(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(resetCalls, 0);

      await _tapResetButton(tester);
      await tester.tap(
        find.byKey(const ValueKey('startup-reset-local-data-confirm')),
      );
      await tester.pumpAndSettle();

      expect(resetCalls, 1);
      expect(find.byKey(const ValueKey('app-ready')), findsOneWidget);
    },
  );
}

Future<void> _tapResetButton(WidgetTester tester) async {
  final button = find.byKey(const ValueKey('startup-reset-local-data'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}
