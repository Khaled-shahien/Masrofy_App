import 'dart:async';

import '../support/app_fonts.dart';

/// Contrast is measured on the glyphs a user sees, on every host.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await loadAppFonts();
  await testMain();
}
