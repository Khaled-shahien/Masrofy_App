import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/security/boot_clock.dart';

void main() {
  test('reads a boot clock that only moves forward', () async {
    final first = elapsedSinceBoot();
    expect(first, isNotNull);
    expect(first! > Duration.zero, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final second = elapsedSinceBoot()!;
    expect(second - first >= const Duration(milliseconds: 10), isTrue);
  });
}
