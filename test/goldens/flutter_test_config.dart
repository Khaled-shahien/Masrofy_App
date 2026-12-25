import 'dart:async';

import '../support/app_fonts.dart';

/// Goldens must show the glyphs a user sees.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await loadAppFonts();
  await testMain();
}
