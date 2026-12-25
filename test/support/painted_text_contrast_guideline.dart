import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Checks the colour each text is painted in against the pixels around it.
///
/// Flutter's own `textContrastGuideline` guesses both colours from the most
/// frequent pixels. That is wrong on a gradient, where it compares the
/// background with itself, and it depends on how the host draws the glyphs.
/// The limits are the same: WCAG AA, 4.5:1, or 3:1 for large text.
class PaintedTextContrastGuideline extends AccessibilityGuideline {
  const PaintedTextContrastGuideline();

  static const _ratioNormalText = 4.5;
  static const _ratioLargeText = 3.0;

  /// Rounding of 8-bit colours, as in Flutter's guideline.
  static const _tolerance = 0.01;

  @override
  String get description => 'Painted text contrast should follow WCAG AA';

  @override
  Future<Evaluation> evaluate(WidgetTester tester) async {
    final view = tester.binding.renderViews.single;
    final pixels = await _capture(tester, view);
    var result = const Evaluation.pass();
    var checked = 0;
    for (final element in find.byType(RichText).hitTestable().evaluate()) {
      final paragraph = element.renderObject! as RenderParagraph;
      final style = paragraph.text.style;
      final text = paragraph.text.toPlainText(includePlaceholders: false);
      if (style?.color == null || text.trim().isEmpty || _isIcon(style!)) {
        continue;
      }
      if (_isDisabled(tester, element)) {
        continue;
      }
      final bounds = MatrixUtils.transformRect(
        paragraph.getTransformTo(null),
        paragraph.paintBounds,
      );
      final background = pixels.around(bounds);
      if (background == null) {
        continue;
      }
      checked++;
      final color = style.color!.withValues(
        alpha: style.color!.a * _opacityAbove(element),
      );
      final ratio = background
          .map((pixel) => _contrast(Color.alphaBlend(color, pixel), pixel))
          .reduce((a, b) => a < b ? a : b);
      final required = _isLarge(style) ? _ratioLargeText : _ratioNormalText;
      if (ratio < required - _tolerance) {
        result += Evaluation.fail(
          '"$text" at $bounds: expected a contrast of at least $required '
          'but found ${ratio.toStringAsFixed(2)} for ${_hex(color)} on '
          '${background.map(_hex).join(' to ')} at ${style.fontSize} px.\n',
        );
      }
    }
    // A check that measured nothing must not look like a pass.
    return checked == 0
        ? const Evaluation.fail('No text was found to measure.')
        : result;
  }

  static bool _isIcon(TextStyle style) =>
      style.fontFamily?.contains('Icons') ?? false;

  static bool _isLarge(TextStyle style) {
    final size = style.fontSize ?? 14;
    final bold = (style.fontWeight ?? FontWeight.normal).value >= 700;
    return size >= 24 || (bold && size >= 18.66);
  }

  static bool _isDisabled(WidgetTester tester, Element element) {
    final node = tester.getSemantics(
      find.byElementPredicate((candidate) => candidate == element),
    );
    return node.flagsCollection.isEnabled == ui.Tristate.isFalse;
  }

  static double _opacityAbove(Element element) {
    var opacity = 1.0;
    element.visitAncestorElements((ancestor) {
      final widget = ancestor.widget;
      if (widget is Opacity) {
        opacity *= widget.opacity;
      } else if (widget is FadeTransition) {
        opacity *= widget.opacity.value;
      }
      return true;
    });
    return opacity;
  }

  static Future<_Pixels> _capture(WidgetTester tester, RenderView view) async {
    late _Pixels pixels;
    await tester.binding.runAsync(() async {
      final layer = view.debugLayer! as OffsetLayer;
      final image = await layer.toImage(
        view.paintBounds,
        pixelRatio: 1 / view.flutterView.devicePixelRatio,
      );
      final data = await image.toByteData();
      pixels = _Pixels(data!, image.width, image.height);
      image.dispose();
    });
    return pixels;
  }
}

String _hex(Color color) =>
    '#${color.toARGB32().toRadixString(16).padLeft(8, '0')}';

double _contrast(Color a, Color b) {
  final first = a.computeLuminance() + 0.05;
  final second = b.computeLuminance() + 0.05;
  return first > second ? first / second : second / first;
}

class _Pixels {
  const _Pixels(this._data, this._width, this._height);

  final ByteData _data;
  final int _width;
  final int _height;

  /// The darkest and the lightest background next to [text].
  ///
  /// The ring around the text can also touch a border, a dot or a neighbour.
  /// Those stand out from the background, while a gradient changes slowly, so
  /// only pixels close to the middle one count.
  ///
  /// Null when the text is not on screen.
  List<Color>? around(Rect text) {
    final outer = text.inflate(2);
    final ring = <Color>[];
    void add(int x, int y) {
      if (x >= 0 && y >= 0 && x < _width && y < _height) {
        ring.add(_at(x, y));
      }
    }

    for (var x = outer.left.floor(); x <= outer.right.ceil(); x++) {
      add(x, outer.top.floor());
      add(x, outer.bottom.ceil());
    }
    for (var y = outer.top.floor(); y <= outer.bottom.ceil(); y++) {
      add(outer.left.floor(), y);
      add(outer.right.ceil(), y);
    }
    if (ring.isEmpty) {
      return null;
    }
    ring.sort((a, b) => a.computeLuminance().compareTo(b.computeLuminance()));
    final middle = ring[ring.length ~/ 2];
    final background = ring.where((c) => _contrast(c, middle) < 1.5).toList();
    return [background.first, background.last];
  }

  Color _at(int x, int y) {
    final offset = (y * _width + x) * 4;
    return Color.fromARGB(
      255,
      _data.getUint8(offset),
      _data.getUint8(offset + 1),
      _data.getUint8(offset + 2),
    );
  }
}
