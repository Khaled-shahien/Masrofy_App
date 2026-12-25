import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the Android notification icon exists and survives shrinking', () {
    const res = 'android/app/src/main/res';
    final gateway = File(
      'lib/core/notifications/fln_notification_gateway.dart',
    ).readAsStringSync();
    final icon = RegExp(
      r"AndroidInitializationSettings\('(\w+)'\)",
    ).firstMatch(gateway)?.group(1);

    // A launcher icon would show up as an empty circle.
    expect(icon, isNotNull, reason: 'expected the name of a drawable');
    expect(File('$res/drawable/$icon.xml').existsSync(), isTrue);
    expect(
      File('$res/raw/keep.xml').readAsStringSync(),
      contains('@drawable/$icon'),
    );
  });
}
