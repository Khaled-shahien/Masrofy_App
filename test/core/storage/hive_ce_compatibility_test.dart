import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:masrofy/data/models/financial_transaction_model.dart';
import 'package:masrofy/domain/value_objects/money.dart';

import '../../support/json.dart';

/// Proves databases written by the original `hive` 2.2.3 package (shipped in
/// earlier app versions) open unchanged with `hive_ce` (DECISIONS D-007).
void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('masrofy_hive_compat');
    for (final file in Directory('test/fixtures/hive_v2_2_3').listSync()) {
      if (file is File && file.path.endsWith('.hive')) {
        await file.copy('${dir.path}/${file.uri.pathSegments.last}');
      }
    }
    Hive.init(dir.path);
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('reads encrypted and plain boxes written by hive 2.2.3', () async {
    final key = List<int>.generate(32, (index) => index);
    final transactions = await Hive.openBox<String>(
      'transactions_v2',
      encryptionCipher: HiveAesCipher(key),
    );
    final metadata = await Hive.openBox<String>('storage_metadata_v1');

    expect(transactions.keys, unorderedEquals(['tx-1', 'tx-3']));
    expect(transactions.get('tx-3'), 'ملاحظة عربية');
    final model = FinancialTransactionModel.fromJson(
      decodeJsonMap(transactions.get('tx-1')!),
    );
    expect(model.amount, const Money.minor(1250));
    expect(metadata.get('schemaVersion'), '3');
  });
}
