import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/diagnostics/app_logger.dart';
import 'package:masrofy/core/diagnostics/file_log_sink_io.dart';

void main() {
  AppLogger logger({LogSink? sink, int capacity = 200}) => AppLogger(
    sink: sink,
    capacity: capacity,
    now: () => DateTime.utc(2026, 11, 10, 12),
    debugPrintEnabled: false,
  );

  test('scrubs every digit so amounts and PINs cannot be logged', () {
    expect(
      AppLogger.scrub('saved 1,500.25 EGP pin 1234'),
      'saved #,#.# EGP pin #',
    );
    expect(AppLogger.scrub('مبلغ ١٥٠٠ جنيه'), 'مبلغ # جنيه');
    expect(AppLogger.scrub('x' * 300).length, 201);
  });

  test('records errors by type only, never their message', () {
    final log = logger();
    try {
      throw const FormatException('amount 1234.50 for note "rent"');
    } on FormatException catch (error, stack) {
      log.error('backup', error, stackTrace: stack, context: 'restore failed');
    }

    final entry = log.entries.single;
    expect(entry.level, LogLevel.error);
    expect(entry.errorType, 'FormatException');
    expect(entry.message, 'restore failed');
    expect(jsonEncode(entry.toJson()), isNot(contains('rent')));
    expect(jsonEncode(entry.toJson()), isNot(contains('1234')));
    expect(entry.stackTrace, isNotNull);
  });

  test('keeps only the newest entries up to capacity', () {
    final log = logger(capacity: 3);
    for (final name in ['a', 'b', 'c', 'd', 'e']) {
      log.info(name, 'event');
    }
    expect(log.entries.map((entry) => entry.source), ['c', 'd', 'e']);
  });

  test('persists and restores across sessions', () async {
    final sink = MemoryLogSink();
    final first = logger(sink: sink)..warning('lock', 'secure storage busy');
    await first.flush();

    final second = logger(sink: sink);
    await second.restore();

    expect(second.entries.single.message, 'secure storage busy');
  });

  test('exports a header line followed by one JSON line per entry', () {
    final log = logger()
      ..info('startup', 'ready')
      ..warning('export', 'cancelled');

    final lines = log.exportAsText(appVersion: '1.0.0+1').trim().split('\n');

    expect(lines, hasLength(3));
    expect(jsonDecode(lines.first), containsPair('appVersion', '1.0.0+1'));
    expect(jsonDecode(lines.last), containsPair('source', 'export'));
  });

  test('FileLogSink round-trips entries through disk', () async {
    final dir = await Directory.systemTemp.createTemp('masrofy_log');
    addTearDown(() => dir.delete(recursive: true));
    final sink = FileLogSink(File('${dir.path}/log.json'));

    expect(await sink.load(), isEmpty);
    final log = logger(sink: sink)..info('startup', 'ready');
    await log.flush();

    final restored = await sink.load();
    expect(restored.single.source, 'startup');
  });
}
