// Fails when line coverage of the domain and state-management layers drops
// below the target. Usage (after `flutter test --coverage`):
//   dart run tool/coverage_gate.dart [coverage/lcov.info] [minPercent]
// ignore_for_file: avoid_print
import 'dart:io';

const _gatedPrefixes = ['lib/domain/', 'lib/presentation/cubits/'];

void main(List<String> args) {
  final path = args.isNotEmpty ? args[0] : 'coverage/lcov.info';
  final minimum = args.length > 1 ? double.parse(args[1]) : 80.0;
  final file = File(path);
  if (!file.existsSync()) {
    stderr.writeln('Coverage file not found: $path');
    exit(2);
  }

  final found = <String, int>{};
  final hit = <String, int>{};
  String? current;
  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      final source = line.substring(3).replaceAll(r'\', '/');
      final index = source.indexOf('lib/');
      final relative = index < 0 ? source : source.substring(index);
      current = _gatedPrefixes.firstWhere(
        relative.startsWith,
        orElse: () => '',
      );
      if (relative.endsWith('.g.dart') || relative.endsWith('.freezed.dart')) {
        current = '';
      }
    } else if (current != null && current.isNotEmpty) {
      if (line.startsWith('LF:')) {
        found[current] = (found[current] ?? 0) + int.parse(line.substring(3));
      } else if (line.startsWith('LH:')) {
        hit[current] = (hit[current] ?? 0) + int.parse(line.substring(3));
      }
    }
  }

  var failed = false;
  for (final prefix in _gatedPrefixes) {
    final total = found[prefix] ?? 0;
    final covered = hit[prefix] ?? 0;
    final percent = total == 0 ? 100.0 : covered * 100 / total;
    final ok = percent >= minimum;
    failed |= !ok;
    print(
      '${ok ? 'OK  ' : 'FAIL'} $prefix ${percent.toStringAsFixed(1)}% '
      '($covered/$total, minimum $minimum%)',
    );
  }
  exit(failed ? 1 : 0);
}
