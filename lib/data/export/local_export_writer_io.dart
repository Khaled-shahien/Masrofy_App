import 'package:file_picker/file_picker.dart';

import '../../domain/entities/exported_file.dart';

/// Saves export files where the user chooses, through the system
/// "Save as" UI (Storage Access Framework on Android, the document picker on
/// iOS, a native dialog on desktop). Files therefore land in user-visible
/// storage (Downloads, Files, Drive) and survive uninstalling the app
/// (AUDIT H-6, DECISIONS D-008). No storage permission is needed.
class LocalExportWriter {
  const LocalExportWriter({FilePicker? filePicker}) : _filePicker = filePicker;

  final FilePicker? _filePicker;

  /// Returns the saved location, or `null` if the user cancelled.
  Future<String?> write(ExportedFile file) {
    final extension = file.fileName.contains('.')
        ? file.fileName.split('.').last
        : null;
    return (_filePicker ?? FilePicker.platform).saveFile(
      fileName: file.fileName,
      bytes: file.bytes,
      type: extension == null ? FileType.any : FileType.custom,
      allowedExtensions: extension == null ? null : [extension],
    );
  }
}
