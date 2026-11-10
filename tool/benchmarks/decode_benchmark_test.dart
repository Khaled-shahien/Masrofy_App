// Run explicitly: flutter test tool/benchmarks/decode_benchmark_test.dart
// Measures how long a full snapshot read of the transactions box takes
// (every box change triggers one per watching cubit).
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:masrofy/data/datasources/transactions/transaction_local_data_source.dart';
import 'package:masrofy/data/models/financial_transaction_model.dart';
import 'package:masrofy/domain/entities/transaction_type.dart';
import 'package:masrofy/domain/value_objects/money.dart';

void main() {
  test('snapshot read of 5000 transactions', () async {
    final dir = await Directory.systemTemp.createTemp('masrofy_bench');
    addTearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
    Hive.init(dir.path);
    final box = await Hive.openBox<String>(
      'transactions_v2',
      encryptionCipher: HiveAesCipher(List<int>.generate(32, (i) => i)),
    );
    final source = HiveTransactionLocalDataSource(box);
    final random = Random(1);
    for (var index = 0; index < 5000; index++) {
      await source.saveTransaction(
        FinancialTransactionModel(
          id: 'tx-$index',
          type: TransactionType.expense,
          amount: Money.minor(random.nextInt(500000)),
          categoryId: 'expense_food_drink',
          date: DateTime(2026).add(Duration(hours: index)),
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          note: 'note $index',
        ),
      );
    }

    final timings = <int>[];
    for (var run = 0; run < 6; run++) {
      if (run == 3) {
        // One record changes, as after a typical edit.
        final first = (await source.getTransactions()).first;
        await source.saveTransaction(
          FinancialTransactionModel.fromJson(
            first.toJson()..['note'] = 'edited',
          ),
        );
      }
      final stopwatch = Stopwatch()..start();
      final records = await source.getTransactions();
      timings.add(stopwatch.elapsedMicroseconds);
      expect(records, hasLength(5000));
    }
    // ignore: avoid_print
    print('snapshot read µs: $timings');

    final values = box.values.toList();
    final sw = Stopwatch()..start();
    final raw = box.values.toList();
    final tValues = sw.elapsedMicroseconds;
    sw.reset();
    final decoded = [
      for (final v in values) jsonDecode(v) as Map<String, dynamic>,
    ];
    final tJson = sw.elapsedMicroseconds;
    sw.reset();
    for (final json in decoded) {
      FinancialTransactionModel.fromJson(json);
    }
    final tModel = sw.elapsedMicroseconds;
    // ignore: avoid_print
    print(
      'values µs=$tValues (${raw.length}) jsonDecode µs=$tJson fromJson µs=$tModel',
    );
  });
}
