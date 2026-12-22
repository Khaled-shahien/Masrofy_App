import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:masrofy/data/datasources/replace_box.dart';

void main() {
  late Directory directory;
  late Box<String> box;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('masrofy_replace_box');
    Hive.init(directory.path);
    box = await Hive.openBox<String>('records');
  });

  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('replaces everything and keeps only the new entries', () async {
    await box.putAll({'a': 'old', 'b': 'old'});

    await replaceBoxContents(box, {'b': 'new', 'c': 'new'});

    expect(box.toMap(), {'b': 'new', 'c': 'new'});
  });

  test('the box is never empty while it is being replaced', () async {
    await box.putAll({'a': 'old', 'b': 'old'});
    final sizes = <int>[];
    final subscription = box.watch().listen((_) => sizes.add(box.length));

    await replaceBoxContents(box, {'c': 'new', 'd': 'new'});
    await pumpEventQueue();
    await subscription.cancel();

    expect(sizes, isNotEmpty);
    expect(sizes, everyElement(greaterThanOrEqualTo(2)));
  });
}
