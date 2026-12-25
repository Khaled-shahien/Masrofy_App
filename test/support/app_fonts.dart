import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the app's bundled fonts so tests draw real Arabic and Latin glyphs
/// instead of the placeholder test font.
///
/// Without this, Arabic text depends on the fonts of the host: a Linux
/// machine without one draws nothing, and a contrast check then measures
/// the border around the text instead of the text.
Future<void> loadAppFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/noto/$file'));
    }
    await loader.load();
  }

  await load('NotoSans', ['NotoSans-Regular.ttf', 'NotoSans-Bold.ttf']);
  await load('NotoSansArabic', [
    'NotoSansArabic-Regular.ttf',
    'NotoSansArabic-Bold.ttf',
  ]);
  // Material icons ship with the Flutter SDK, not with the app.
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null) {
    final icons = File(
      '$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    );
    if (icons.existsSync()) {
      final loader = FontLoader('MaterialIcons')
        ..addFont(
          Future.value(ByteData.sublistView(icons.readAsBytesSync())),
        );
      await loader.load();
    }
  }
}
