import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Severity of a diagnostic event.
enum LogLevel { info, warning, error }

/// One diagnostic event. Contains no financial data by construction: only a
/// short source tag, the error *type*, a scrubbed message and a stack trace.
@immutable
class LogEntry {
  const LogEntry({
    required this.time,
    required this.level,
    required this.source,
    required this.message,
    this.errorType,
    this.stackTrace,
  });

  factory LogEntry.fromJson(Map<String, dynamic> json) {
    return LogEntry(
      time: DateTime.tryParse(json['time'] as String? ?? '') ?? DateTime(0),
      level: LogLevel.values.asNameMap()[json['level']] ?? LogLevel.info,
      source: json['source'] as String? ?? 'unknown',
      message: json['message'] as String? ?? '',
      errorType: json['errorType'] as String?,
      stackTrace: json['stackTrace'] as String?,
    );
  }

  final DateTime time;
  final LogLevel level;
  final String source;
  final String message;
  final String? errorType;
  final String? stackTrace;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'time': time.toUtc().toIso8601String(),
    'level': level.name,
    'source': source,
    'message': message,
    if (errorType != null) 'errorType': errorType,
    if (stackTrace != null) 'stackTrace': stackTrace,
  };
}

/// Persists log entries between launches (a small private file on device).
abstract interface class LogSink {
  Future<List<LogEntry>> load();

  Future<void> save(List<LogEntry> entries);
}

/// Sink that keeps nothing; used in tests and when the file is unavailable.
class MemoryLogSink implements LogSink {
  List<LogEntry> saved = const [];

  @override
  Future<List<LogEntry>> load() async => saved;

  @override
  Future<void> save(List<LogEntry> entries) async {
    saved = List<LogEntry>.unmodifiable(entries);
  }
}

/// Local, privacy-preserving diagnostics log (AUDIT M-7, DECISIONS D-003).
///
/// Nothing ever leaves the device unless the user explicitly exports the
/// diagnostics file. Messages are scrubbed of digits so amounts, dates and
/// PIN attempts cannot leak, and exception messages from storage/parsing are
/// never recorded verbatim — only their runtime type.
class AppLogger {
  AppLogger({
    LogSink? sink,
    this.capacity = 200,
    DateTime Function()? now,
    this.debugPrintEnabled = kDebugMode,
  }) : _sink = sink ?? MemoryLogSink(),
       _now = now ?? DateTime.now;

  /// Process-wide instance, replaced in `bootstrap` with a file-backed sink.
  static AppLogger instance = AppLogger();

  final int capacity;
  final bool debugPrintEnabled;
  final LogSink _sink;
  final DateTime Function() _now;
  final List<LogEntry> _entries = <LogEntry>[];
  Future<void> _pendingSave = Future<void>.value();

  List<LogEntry> get entries => List<LogEntry>.unmodifiable(_entries);

  /// Loads entries persisted by earlier sessions.
  Future<void> restore() async {
    try {
      final previous = await _sink.load();
      _entries
        ..insertAll(0, previous)
        ..removeRange(
          0,
          (_entries.length - capacity).clamp(0, _entries.length),
        );
    } on Object {
      // A corrupt log file must never block startup.
    }
  }

  void info(String source, String message) =>
      _add(LogLevel.info, source, message);

  void warning(String source, String message) =>
      _add(LogLevel.warning, source, message);

  /// Records [error] by type and [stackTrace]. [context] is a short,
  /// developer-written description and is scrubbed like every message.
  void error(
    String source,
    Object error, {
    StackTrace? stackTrace,
    String context = '',
  }) {
    _add(
      LogLevel.error,
      source,
      context,
      errorType: error.runtimeType.toString(),
      stackTrace: stackTrace,
    );
  }

  /// JSON lines suitable for a user-initiated diagnostics export.
  String exportAsText({required String appVersion}) {
    final buffer = StringBuffer()
      ..writeln(
        jsonEncode({
          'app': 'Masrofy',
          'appVersion': appVersion,
          'exportedAt': _now().toUtc().toIso8601String(),
          'platform': defaultTargetPlatform.name,
          'entries': _entries.length,
        }),
      );
    for (final entry in _entries) {
      buffer.writeln(jsonEncode(entry.toJson()));
    }
    return buffer.toString();
  }

  Future<void> clear() async {
    _entries.clear();
    await _persist();
  }

  /// Waits for pending writes (tests and app shutdown).
  Future<void> flush() => _pendingSave;

  void _add(
    LogLevel level,
    String source,
    String message, {
    String? errorType,
    StackTrace? stackTrace,
  }) {
    final entry = LogEntry(
      time: _now(),
      level: level,
      source: scrub(source),
      message: scrub(message),
      errorType: errorType,
      stackTrace: stackTrace == null ? null : _trimStack(stackTrace),
    );
    _entries.add(entry);
    if (_entries.length > capacity) {
      _entries.removeRange(0, _entries.length - capacity);
    }
    if (debugPrintEnabled) {
      debugPrint(
        '[${entry.level.name}] ${entry.source}: ${entry.message}'
        '${errorType == null ? '' : ' ($errorType)'}',
      );
    }
    unawaited(_persist());
  }

  Future<void> _persist() {
    final snapshot = List<LogEntry>.of(_entries);
    _pendingSave = _pendingSave.then((_) async {
      try {
        await _sink.save(snapshot);
      } on Object {
        // Logging must never crash the app.
      }
    });
    return _pendingSave;
  }

  /// Replaces every run of digits (ASCII or Arabic-Indic) with `#` and caps
  /// the length, so no amount, date, phone number or PIN can be logged.
  @visibleForTesting
  static String scrub(String text) {
    final scrubbed = text.replaceAll(
      RegExp('[0-9٠-٩۰-۹]+'),
      '#',
    );
    return scrubbed.length > 200 ? '${scrubbed.substring(0, 200)}…' : scrubbed;
  }

  static String _trimStack(StackTrace stackTrace) {
    final lines = stackTrace.toString().split('\n');
    return lines.take(25).join('\n');
  }
}
