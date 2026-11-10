import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'app_logger.dart';

/// Creates a sink storing diagnostics in the app's private support
/// directory (not backed up, not user-visible, removed on uninstall).
Future<LogSink> createFileLogSink() async {
  try {
    final directory = await getApplicationSupportDirectory();
    return FileLogSink(File('${directory.path}/diagnostics_v1.json'));
  } on Object {
    return MemoryLogSink();
  }
}

class FileLogSink implements LogSink {
  FileLogSink(this._file);

  final File _file;

  @override
  Future<List<LogEntry>> load() async {
    if (!await _file.exists()) {
      return const [];
    }
    final decoded = jsonDecode(await _file.readAsString());
    if (decoded is! List) {
      return const [];
    }
    return [
      for (final item in decoded)
        if (item is Map<String, dynamic>) LogEntry.fromJson(item),
    ];
  }

  @override
  Future<void> save(List<LogEntry> entries) async {
    final temporary = File('${_file.path}.tmp');
    await temporary.writeAsString(
      jsonEncode([for (final entry in entries) entry.toJson()]),
      flush: true,
    );
    await temporary.rename(_file.path);
  }
}
