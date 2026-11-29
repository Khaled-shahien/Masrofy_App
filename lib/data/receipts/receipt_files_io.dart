import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'receipt_store.dart';

/// Receipt files in the app's private support folder (not user-visible,
/// excluded from OS cloud backup as the rest of the app data, removed on
/// uninstall).
class PlatformReceiptFiles implements ReceiptFiles {
  PlatformReceiptFiles({Future<Directory> Function()? root})
    : _root = root ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _root;
  Directory? _dir;

  Future<Directory> _folder() async {
    final cached = _dir;
    if (cached != null) {
      return cached;
    }
    final dir = Directory('${(await _root()).path}/receipts');
    await dir.create(recursive: true);
    return _dir = dir;
  }

  File _file(Directory dir, String name) {
    if (name.contains('/') || name.contains(r'\') || name.contains('..')) {
      throw ArgumentError.value(name, 'name');
    }
    return File('${dir.path}/$name');
  }

  @override
  Future<void> write(String name, Uint8List bytes) async {
    final dir = await _folder();
    // Write then rename, so a crash never leaves half a photo.
    final temp = _file(dir, '$name.tmp');
    await temp.writeAsBytes(bytes, flush: true);
    await temp.rename(_file(dir, name).path);
  }

  @override
  Future<Uint8List?> read(String name) async {
    final file = _file(await _folder(), name);
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> delete(String name) async {
    final file = _file(await _folder(), name);
    if (await file.exists()) {
      await file.delete();
    }
  }

  @override
  Future<List<String>> list() async {
    final dir = await _folder();
    return [
      await for (final entity in dir.list())
        if (entity is File) entity.uri.pathSegments.last,
    ];
  }

  @override
  Future<void> deleteAll() async {
    final dir = await _folder();
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
    _dir = null;
  }
}

/// Whether this platform can store receipt photos.
const receiptFilesSupported = true;
