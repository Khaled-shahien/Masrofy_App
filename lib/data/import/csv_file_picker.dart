import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

class PickedCsvFile {
  const PickedCsvFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

enum CsvFilePickerFailure { invalidExtension, emptyFile, tooLarge }

class CsvFilePickerException implements Exception {
  const CsvFilePickerException(this.failure);

  final CsvFilePickerFailure failure;

  @override
  String toString() => 'CsvFilePickerException($failure)';
}

abstract interface class CsvFilePicker {
  /// `null` when the user cancels.
  Future<PickedCsvFile?> pickCsvFile();
}

class PlatformCsvFilePicker implements CsvFilePicker {
  const PlatformCsvFilePicker({
    this._filePicker,
    this.maxBytes = 2 * 1024 * 1024,
  });

  /// Files larger than this are rejected before parsing (PHASE_01 S-5).
  final int maxBytes;
  final FilePicker? _filePicker;

  @override
  Future<PickedCsvFile?> pickCsvFile() async {
    final picker = _filePicker ?? FilePicker.platform;
    final result = await picker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'txt'],
      withData: true,
    );
    // file_picker copies the chosen file into the app cache; the bytes are
    // already in memory, so the plaintext copy is removed at once.
    await _clearTemporaryCopies(picker);
    if (result == null || result.files.isEmpty) {
      return null;
    }
    final file = result.files.single;
    final name = file.name.toLowerCase();
    if (!name.endsWith('.csv') && !name.endsWith('.txt')) {
      throw const CsvFilePickerException(CsvFilePickerFailure.invalidExtension);
    }
    if (file.size > maxBytes) {
      throw const CsvFilePickerException(CsvFilePickerFailure.tooLarge);
    }
    final bytes = file.bytes;
    if (file.size <= 0 || bytes == null || bytes.isEmpty) {
      throw const CsvFilePickerException(CsvFilePickerFailure.emptyFile);
    }
    return PickedCsvFile(name: file.name, bytes: bytes);
  }
}

class InMemoryCsvFilePicker implements CsvFilePicker {
  InMemoryCsvFilePicker([this.nextFile]);

  PickedCsvFile? nextFile;

  @override
  Future<PickedCsvFile?> pickCsvFile() async => nextFile;
}

Future<void> _clearTemporaryCopies(FilePicker picker) async {
  try {
    await picker.clearTemporaryFiles();
  } on Object {
    // Not supported on every platform; nothing sensitive is kept there.
  }
}
