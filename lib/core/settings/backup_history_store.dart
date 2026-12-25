import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';

/// When this phone last saved a backup file, and until when the reminder on
/// Home stays quiet.
class BackupHistory extends Equatable {
  const BackupHistory({this.lastBackupAt, this.snoozedUntil});

  final DateTime? lastBackupAt;
  final DateTime? snoozedUntil;

  @override
  List<Object?> get props => [lastBackupAt, snoozedUntil];
}

/// Device-local, so it is not part of a backup: a file restored on another
/// phone says nothing about the files saved from that phone.
abstract interface class BackupHistoryStore {
  ValueListenable<BackupHistory> get history;

  /// A new backup also ends a snooze.
  Future<void> recordBackup(DateTime at);

  Future<void> snoozeUntil(DateTime until);

  /// After every record was deleted there is nothing to back up.
  Future<void> clear();
}

class HiveBackupHistoryStore implements BackupHistoryStore {
  HiveBackupHistoryStore(this._box);

  static const _lastKey = 'lastBackupAt';
  static const _snoozeKey = 'backupReminderSnoozedUntil';

  final Box<String> _box;
  late final _history = ValueNotifier(_read());

  BackupHistory _read() => BackupHistory(
    lastBackupAt: DateTime.tryParse(_box.get(_lastKey) ?? ''),
    snoozedUntil: DateTime.tryParse(_box.get(_snoozeKey) ?? ''),
  );

  @override
  ValueListenable<BackupHistory> get history => _history;

  @override
  Future<void> recordBackup(DateTime at) async {
    await _box.put(_lastKey, at.toIso8601String());
    await _box.delete(_snoozeKey);
    _history.value = _read();
  }

  @override
  Future<void> snoozeUntil(DateTime until) async {
    await _box.put(_snoozeKey, until.toIso8601String());
    _history.value = _read();
  }

  @override
  Future<void> clear() async {
    await _box.deleteAll([_lastKey, _snoozeKey]);
    _history.value = _read();
  }
}

class InMemoryBackupHistoryStore implements BackupHistoryStore {
  InMemoryBackupHistoryStore([BackupHistory history = const BackupHistory()])
    : _history = ValueNotifier(history);

  final ValueNotifier<BackupHistory> _history;

  @override
  ValueListenable<BackupHistory> get history => _history;

  @override
  Future<void> recordBackup(DateTime at) async =>
      _history.value = BackupHistory(lastBackupAt: at);

  @override
  Future<void> snoozeUntil(DateTime until) async =>
      _history.value = BackupHistory(
        lastBackupAt: _history.value.lastBackupAt,
        snoozedUntil: until,
      );

  @override
  Future<void> clear() async => _history.value = const BackupHistory();
}
