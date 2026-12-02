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

final _uuidName = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}',
);
final _imageFile = RegExp(
  r'\.(jpe?g|png|heic|heif|webp|gif)$',
  caseSensitive: false,
);

/// Deletes the plaintext copies `image_picker` leaves in the app cache
/// (camera originals and gallery copies named by UUID, resized
/// `scaled_*` files) once the encrypted receipt is stored. [picked] is the
/// returned file, deleted wherever it is. Best effort: never throws.
Future<void> deletePickerTemporaryFiles({
  String? picked,
  Directory? cache,
}) async {
  Future<void> remove(FileSystemEntity entity) async {
    try {
      if (await entity.exists()) {
        await entity.delete(recursive: true);
      }
    } on Object {
      // Another process may hold it; the next start retries.
    }
  }

  if (picked != null) {
    await remove(File(picked));
  }
  try {
    final folder = cache ?? await getTemporaryDirectory();
    if (!await folder.exists()) {
      return;
    }
    await for (final entity in folder.list()) {
      final name = entity.uri.pathSegments.lastWhere(
        (segment) => segment.isNotEmpty,
        orElse: () => '',
      );
      final isPickerDir = entity is Directory && _uuidName.hasMatch(name);
      final isPickerImage =
          entity is File &&
          _imageFile.hasMatch(name) &&
          (name.startsWith('scaled_') ||
              name.startsWith('image_picker') ||
              _uuidName.hasMatch(name));
      if (isPickerDir || isPickerImage) {
        await remove(entity);
      }
    }
  } on Object {
    // No cache directory on this platform.
  }
}
