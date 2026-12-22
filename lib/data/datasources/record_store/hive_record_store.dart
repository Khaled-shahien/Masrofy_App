import 'dart:async';
import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../../../domain/repositories/record_store.dart';
import '../decode_cache.dart';
import '../replace_box.dart';
import 'record_codec.dart';

/// [RecordStore] backed by an (encrypted) Hive box of JSON strings.
class HiveRecordStore<T> implements RecordStore<T> {
  HiveRecordStore(this._box, this._codec);

  final Box<String> _box;
  final RecordCodec<T> _codec;
  late final _cache = DecodeCache<T>(_codec.fromJson);

  @override
  Future<List<T>> getAll() async =>
      List<T>.unmodifiable(_cache.decodeAll(_box.toMap()));

  @override
  Future<void> save(T record) =>
      _box.put(_codec.idOf(record), jsonEncode(_codec.toJson(record)));

  @override
  Future<void> saveAll(Iterable<T> records) => _box.putAll(<String, String>{
    for (final record in records)
      _codec.idOf(record): jsonEncode(_codec.toJson(record)),
  });

  @override
  Future<void> delete(String id) => _box.delete(id);

  @override
  Future<void> replaceAll(Iterable<T> records) => replaceBoxContents(_box, {
    for (final record in records)
      _codec.idOf(record): jsonEncode(_codec.toJson(record)),
  });

  @override
  Stream<List<T>> watchAll() =>
      watchRecordSnapshots(changes: _box.watch(), load: getAll);
}

/// [RecordStore] kept in memory, used in tests and when storage is absent.
class InMemoryRecordStore<T> implements RecordStore<T> {
  InMemoryRecordStore(this._idOf, [Iterable<T> seed = const []])
    : _records = {for (final record in seed) _idOf(record): record};

  final String Function(T record) _idOf;
  final Map<String, T> _records;
  final StreamController<void> _changes = StreamController<void>.broadcast(
    sync: true,
  );

  @override
  Future<List<T>> getAll() async => List<T>.unmodifiable(_records.values);

  @override
  Future<void> save(T record) async {
    _records[_idOf(record)] = record;
    _changes.add(null);
  }

  @override
  Future<void> saveAll(Iterable<T> records) async {
    for (final record in records) {
      _records[_idOf(record)] = record;
    }
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    _records.remove(id);
    _changes.add(null);
  }

  @override
  Future<void> replaceAll(Iterable<T> records) async {
    _records
      ..clear()
      ..addAll({for (final record in records) _idOf(record): record});
    _changes.add(null);
  }

  @override
  Stream<List<T>> watchAll() =>
      watchRecordSnapshots(changes: _changes.stream, load: getAll);

  Future<void> close() => _changes.close();
}

/// Emits a fresh snapshot on listen and after each change notification.
Stream<List<T>> watchRecordSnapshots<T>({
  required Stream<Object?> changes,
  required Future<List<T>> Function() load,
}) {
  late final StreamController<List<T>> controller;
  StreamSubscription<Object?>? subscription;

  // A batch write reports every key on its own; one snapshot covers them.
  var scheduled = false;

  Future<void> emitSnapshot() async {
    try {
      final snapshot = await load();
      if (!controller.isClosed) {
        controller.add(snapshot);
      }
    } on Object catch (error, stackTrace) {
      if (!controller.isClosed) {
        controller.addError(error, stackTrace);
      }
    }
  }

  void scheduleSnapshot() {
    if (scheduled) {
      return;
    }
    scheduled = true;
    scheduleMicrotask(() {
      scheduled = false;
      unawaited(emitSnapshot());
    });
  }

  controller = StreamController<List<T>>(
    onListen: () {
      subscription = changes.listen(
        (_) => scheduleSnapshot(),
        onError: controller.addError,
        onDone: controller.close,
      );
      unawaited(emitSnapshot());
    },
    onCancel: () => subscription?.cancel(),
  );
  return controller.stream;
}
