@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/data/receipts/receipt_files_io.dart';

void main() {
  test('removes only the picker leftovers from the cache', () async {
    final cache = await Directory.systemTemp.createTemp('masrofy_cache_');
    addTearDown(() => cache.delete(recursive: true));
    Future<File> file(String path) async =>
        File('${cache.path}/$path')..createSync(recursive: true);

    final camera = await file('5f2b4c1e-9a7d-4e21-8b3c-0a1b2c3d4e5f123.jpg');
    final scaled = await file('scaled_IMG_0001.jpg');
    final gallery = await file(
      '0b9e8f7a-6d5c-4b3a-9f8e-7d6c5b4a3f2e/IMG_0002.HEIC',
    );
    final picked = await file('somewhere/returned.jpg');
    final keepNote = await file('notes.txt');
    final keepOther = await file('flutter_engine/shader.bin');
    final keepPhotoName = await file('logo.png');

    await deletePickerTemporaryFiles(picked: picked.path, cache: cache);

    for (final gone in [camera, scaled, gallery, picked]) {
      expect(gone.existsSync(), isFalse, reason: gone.path);
    }
    expect(gallery.parent.existsSync(), isFalse);
    for (final kept in [keepNote, keepOther, keepPhotoName]) {
      expect(kept.existsSync(), isTrue, reason: kept.path);
    }
  });
}
