import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../../core/security/secure_value_store.dart';

export 'receipt_files_stub.dart' if (dart.library.io) 'receipt_files_io.dart';

/// Largest photo accepted (after the picker's own compression).
const maxReceiptBytes = 8 * 1024 * 1024;

class ReceiptTooLargeException implements Exception {
  const ReceiptTooLargeException();
}

/// Receipt photos kept on this device only (DECISIONS D-037).
///
/// Each photo is sealed with AES-256-GCM under a random key held in the
/// platform keystore, with its ID as associated data, so a file copied
/// out of the app's private folder is unreadable and cannot be swapped
/// with another receipt. Photos are not part of backups.
abstract interface class ReceiptStore {
  /// False where photos cannot be stored (web); the UI hides the feature.
  bool get isSupported;

  /// Stores [imageBytes] and returns the new receipt ID.
  Future<String> save(Uint8List imageBytes);

  /// The photo, or `null` when it is not on this device.
  Future<Uint8List?> read(String id);

  Future<void> delete(String id);

  /// IDs of every stored photo.
  Future<Set<String>> ids();

  /// Removes every photo (used by "delete all local data").
  Future<void> deleteAll();
}

/// Raw file access behind [EncryptedReceiptStore]; one implementation per
/// platform.
abstract interface class ReceiptFiles {
  Future<void> write(String name, Uint8List bytes);
  Future<Uint8List?> read(String name);
  Future<void> delete(String name);
  Future<List<String>> list();
  Future<void> deleteAll();
}

class EncryptedReceiptStore implements ReceiptStore {
  EncryptedReceiptStore({
    required ReceiptFiles files,
    required SecureValueStore keys,
    Random? random,
  }) : _files = files,
       _keys = keys,
       _random = random ?? Random.secure();

  static const _keyName = 'receipt_key_v1';
  static const _suffix = '.rcpt';
  static final _idPattern = RegExp(r'^rcpt_[0-9a-f]{32}$');

  final ReceiptFiles _files;
  final SecureValueStore _keys;
  final Random _random;
  final _cipher = AesGcm.with256bits();
  SecretKey? _key;

  @override
  bool get isSupported => true;

  Future<SecretKey> _secretKey({required bool create}) async {
    final cached = _key;
    if (cached != null) {
      return cached;
    }
    final stored = await _keys.read(_keyName);
    if (stored != null) {
      return _key = SecretKey(base64Decode(stored));
    }
    if (!create) {
      throw StateError('No receipt key.');
    }
    final bytes = _randomBytes(32);
    await _keys.write(_keyName, base64Encode(bytes));
    return _key = SecretKey(bytes);
  }

  @override
  Future<String> save(Uint8List imageBytes) async {
    if (imageBytes.length > maxReceiptBytes) {
      throw const ReceiptTooLargeException();
    }
    final id = 'rcpt_${_hex(_randomBytes(16))}';
    final box = await _cipher.encrypt(
      imageBytes,
      secretKey: await _secretKey(create: true),
      nonce: _randomBytes(12),
      aad: utf8.encode(id),
    );
    await _files.write('$id$_suffix', box.concatenation());
    return id;
  }

  @override
  Future<Uint8List?> read(String id) async {
    if (!_idPattern.hasMatch(id)) {
      return null;
    }
    final sealed = await _files.read('$id$_suffix');
    if (sealed == null || sealed.length < 28) {
      return null;
    }
    try {
      final box = SecretBox.fromConcatenation(
        sealed,
        nonceLength: 12,
        macLength: 16,
      );
      final clear = await _cipher.decrypt(
        box,
        secretKey: await _secretKey(create: false),
        aad: utf8.encode(id),
      );
      return Uint8List.fromList(clear);
    } on Object {
      // Missing key, tampering or a damaged file: treat as not available.
      return null;
    }
  }

  @override
  Future<void> delete(String id) async {
    if (_idPattern.hasMatch(id)) {
      await _files.delete('$id$_suffix');
    }
  }

  @override
  Future<Set<String>> ids() async => {
    for (final name in await _files.list())
      if (name.endsWith(_suffix))
        name.substring(0, name.length - _suffix.length),
  };

  @override
  Future<void> deleteAll() async {
    await _files.deleteAll();
    _key = null;
    await _keys.delete(_keyName);
  }

  Uint8List _randomBytes(int length) => Uint8List.fromList([
    for (var i = 0; i < length; i++) _random.nextInt(256),
  ]);

  static String _hex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// Used where photos cannot be stored (web).
class UnsupportedReceiptStore implements ReceiptStore {
  const UnsupportedReceiptStore();

  @override
  bool get isSupported => false;

  @override
  Future<String> save(Uint8List imageBytes) =>
      throw UnsupportedError('Receipts are not supported here.');

  @override
  Future<Uint8List?> read(String id) async => null;

  @override
  Future<void> delete(String id) async {}

  @override
  Future<Set<String>> ids() async => const {};

  @override
  Future<void> deleteAll() async {}
}

/// In-memory files for tests.
class InMemoryReceiptFiles implements ReceiptFiles {
  final Map<String, Uint8List> files = {};

  @override
  Future<void> write(String name, Uint8List bytes) async =>
      files[name] = Uint8List.fromList(bytes);

  @override
  Future<Uint8List?> read(String name) async => files[name];

  @override
  Future<void> delete(String name) async => files.remove(name);

  @override
  Future<List<String>> list() async => files.keys.toList();

  @override
  Future<void> deleteAll() async => files.clear();
}

/// Deletes photos no transaction refers to any more (deleted or replaced
/// receipts). Runs at start-up, after any delete-undo window has passed.
Future<int> removeOrphanReceipts(
  ReceiptStore store,
  Set<String> referenced,
) async {
  var removed = 0;
  for (final id in await store.ids()) {
    if (!referenced.contains(id)) {
      await store.delete(id);
      removed++;
    }
  }
  return removed;
}
