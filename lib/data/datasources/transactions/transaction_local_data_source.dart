import 'dart:async';
import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../../models/financial_transaction_model.dart';
import '../decode_cache.dart';
import '../replace_box.dart';

abstract interface class TransactionLocalDataSource {
  Stream<List<FinancialTransactionModel>> watchTransactions();

  Future<List<FinancialTransactionModel>> getTransactions();

  Future<void> saveTransaction(FinancialTransactionModel transaction);

  Future<void> deleteTransaction(String id);

  /// Writes [transactions] in one batch (insert or overwrite by ID).
  Future<void> saveTransactions(
    Iterable<FinancialTransactionModel> transactions,
  );

  Future<void> replaceTransactions(
    Iterable<FinancialTransactionModel> transactions,
  );
}

class HiveTransactionLocalDataSource implements TransactionLocalDataSource {
  HiveTransactionLocalDataSource(this._box);

  final Box<String> _box;
  late final _cache = DecodeCache<FinancialTransactionModel>(
    FinancialTransactionModel.fromJson,
  );

  @override
  Future<List<FinancialTransactionModel>> getTransactions() async {
    return List<FinancialTransactionModel>.unmodifiable(
      _cache.decodeAll(_box.toMap()),
    );
  }

  @override
  Future<void> saveTransaction(FinancialTransactionModel transaction) {
    return _box.put(transaction.id, jsonEncode(transaction.toJson()));
  }

  @override
  Future<void> deleteTransaction(String id) {
    return _box.delete(id);
  }

  @override
  Future<void> saveTransactions(
    Iterable<FinancialTransactionModel> transactions,
  ) {
    return _box.putAll(<String, String>{
      for (final transaction in transactions)
        transaction.id: jsonEncode(transaction.toJson()),
    });
  }

  @override
  Future<void> replaceTransactions(
    Iterable<FinancialTransactionModel> transactions,
  ) async {
    await replaceBoxContents(_box, {
      for (final transaction in transactions)
        transaction.id: jsonEncode(transaction.toJson()),
    });
  }

  @override
  Stream<List<FinancialTransactionModel>> watchTransactions() =>
      _watchSnapshots(changes: _box.watch(), load: getTransactions);
}

class InMemoryTransactionLocalDataSource implements TransactionLocalDataSource {
  InMemoryTransactionLocalDataSource([
    Iterable<FinancialTransactionModel> seed = const [],
  ]) : _records = {for (final transaction in seed) transaction.id: transaction};

  final Map<String, FinancialTransactionModel> _records;
  final StreamController<void> _changes = StreamController<void>.broadcast(
    sync: true,
  );

  @override
  Future<List<FinancialTransactionModel>> getTransactions() async {
    return List<FinancialTransactionModel>.unmodifiable(_records.values);
  }

  @override
  Future<void> saveTransaction(FinancialTransactionModel transaction) async {
    _records[transaction.id] = transaction;
    _changes.add(null);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    _records.remove(id);
    _changes.add(null);
  }

  @override
  Future<void> saveTransactions(
    Iterable<FinancialTransactionModel> transactions,
  ) async {
    _records.addAll({
      for (final transaction in transactions) transaction.id: transaction,
    });
    _changes.add(null);
  }

  @override
  Future<void> replaceTransactions(
    Iterable<FinancialTransactionModel> transactions,
  ) async {
    _records
      ..clear()
      ..addAll({
        for (final transaction in transactions) transaction.id: transaction,
      });
    _changes.add(null);
  }

  @override
  Stream<List<FinancialTransactionModel>> watchTransactions() =>
      _watchSnapshots(changes: _changes.stream, load: getTransactions);

  Future<void> close() => _changes.close();
}

Stream<List<FinancialTransactionModel>> _watchSnapshots({
  required Stream<Object?> changes,
  required Future<List<FinancialTransactionModel>> Function() load,
}) {
  late final StreamController<List<FinancialTransactionModel>> controller;
  late final StreamSubscription<Object?> subscription;

  Future<void> emitSnapshot() async {
    try {
      controller.add(await load());
    } on Object catch (error, stackTrace) {
      controller.addError(error, stackTrace);
    }
  }

  controller = StreamController<List<FinancialTransactionModel>>(
    onListen: () {
      // A batch write (putAll) fires one change per key; coalesce a burst
      // into a single reload instead of decoding the box once per key.
      var pending = false;
      subscription = changes.listen(
        (_) {
          if (pending) {
            return;
          }
          pending = true;
          scheduleMicrotask(() {
            pending = false;
            unawaited(emitSnapshot());
          });
        },
        onError: controller.addError,
        onDone: controller.close,
      );
      unawaited(emitSnapshot());
    },
    onCancel: () => subscription.cancel(),
  );
  return controller.stream;
}
