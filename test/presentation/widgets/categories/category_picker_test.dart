import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/di/service_locator.dart';
import 'package:masrofy/presentation/widgets/categories/category_picker.dart';

import '../../../support/app_harness.dart';

/// Names under the category icons must fit without breaking mid-word.
void main() {
  setUp(setUpInMemoryApp);
  tearDown(serviceLocator.reset);

  for (final (name, size, minTile) in [
    ('phone', const Size(360, 740), 76.0),
    ('tablet', const Size(800, 1280), 88.0),
  ]) {
    testWidgets('a $name shows category tiles wide enough for their name', (
      tester,
    ) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpInMemoryApp(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      final tiles = find.descendant(
        of: find.byType(CategoryPicker),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is SizedBox &&
              widget.key is ValueKey<String> &&
              (widget.key! as ValueKey<String>).value.startsWith(
                'category-tile-',
              ),
        ),
      );
      expect(tiles, findsAtLeast(4));
      expect(tester.getSize(tiles.first).width, greaterThanOrEqualTo(minTile));
    });
  }
}
