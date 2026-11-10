import 'app_logger.dart';

/// Platforms without a file system keep diagnostics in memory only.
Future<LogSink> createFileLogSink() async => MemoryLogSink();
