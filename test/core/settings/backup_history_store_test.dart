import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:masrofy/core/settings/backup_history_store.dart';

void main() {
  late Directory directory;
  late Box<String> box;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('backup_history');
    Hive.init(directory.path);
    box = await Hive.openBox<String>('settings');
  });

  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  final saved = DateTime(2026, 12, 20, 9, 30);
  final later = DateTime(2027, 1, 3);

  test('remembers the last backup and a snooze across restarts', () async {
    final store = HiveBackupHistoryStore(box);
    expect(store.history.value, const BackupHistory());

    await store.recordBackup(saved);
    await store.snoozeUntil(later);

    expect(
      HiveBackupHistoryStore(box).history.value,
      BackupHistory(lastBackupAt: saved, snoozedUntil: later),
    );
  });

  test('a new backup ends the snooze, and clearing forgets both', () async {
    final store = HiveBackupHistoryStore(box);
    final seen = <BackupHistory>[];
    store.history.addListener(() => seen.add(store.history.value));

    await store.snoozeUntil(later);
    await store.recordBackup(saved);
    await store.clear();

    expect(seen, [
      BackupHistory(snoozedUntil: later),
      BackupHistory(lastBackupAt: saved),
      const BackupHistory(),
    ]);
  });

  test('a damaged value counts as no backup', () async {
    await box.put('lastBackupAt', 'yesterday-ish');
    expect(HiveBackupHistoryStore(box).history.value, const BackupHistory());
  });
}
