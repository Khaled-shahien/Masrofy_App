import 'dart:typed_data';

import 'receipt_store.dart';

/// Placeholder where there is no file system (web); never used because
/// [receiptFilesSupported] is false.
class PlatformReceiptFiles implements ReceiptFiles {
  PlatformReceiptFiles();

  @override
  Future<void> write(String name, Uint8List bytes) =>
      throw UnsupportedError('No file system.');

  @override
  Future<Uint8List?> read(String name) async => null;

  @override
  Future<void> delete(String name) async {}

  @override
  Future<List<String>> list() async => const [];

  @override
  Future<void> deleteAll() async {}
}

/// Whether this platform can store receipt photos.
const receiptFilesSupported = false;

/// No temporary picker files without a file system.
Future<void> deletePickerTemporaryFiles({String? picked}) async {}
