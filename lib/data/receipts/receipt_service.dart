import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import 'receipt_store.dart';

enum ReceiptSource { camera, gallery }

/// Takes or chooses a photo; `null` when the user cancels.
abstract interface class ReceiptPicker {
  Future<Uint8List?> pick(ReceiptSource source);
}

/// The only file that imports `image_picker`. Photos are downscaled and
/// re-encoded by the picker (≤ 1600 px, JPEG quality 80, ~200–400 KB),
/// which also drops most camera metadata such as GPS location.
class PlatformReceiptPicker implements ReceiptPicker {
  PlatformReceiptPicker([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<Uint8List?> pick(ReceiptSource source) async {
    final file = await _picker.pickImage(
      source: source == ReceiptSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
      requestFullMetadata: false,
    );
    if (file == null) {
      return null;
    }
    try {
      return await file.readAsBytes();
    } finally {
      // The picker's plaintext copy must not outlive the encrypted one.
      await deletePickerTemporaryFiles(picked: file.path);
    }
  }
}

/// Receipt photos for the UI: pick, store, read.
class ReceiptService {
  const ReceiptService({required this.store, required ReceiptPicker picker})
    : _picker = picker;

  final ReceiptStore store;
  final ReceiptPicker _picker;

  bool get isSupported => store.isSupported;

  /// Picks and stores a photo; returns its ID, or `null` when cancelled.
  /// Throws [ReceiptTooLargeException] for oversized images.
  Future<String?> pickAndStore(ReceiptSource source) async {
    final bytes = await _picker.pick(source);
    if (bytes == null || bytes.isEmpty) {
      return null;
    }
    return store.save(bytes);
  }

  Future<Uint8List?> read(String id) => store.read(id);
}
