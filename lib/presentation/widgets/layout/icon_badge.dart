import 'package:flutter/material.dart';

/// An icon on a soft tile of its own colour: categories, accounts, goals and
/// settings all use it, so a colour is always read together with a shape.
class IconBadge extends StatelessWidget {
  const IconBadge({
    required this.icon,
    required this.color,
    this.size = 44,
    super.key,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // The name next to it says what the icon means.
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: dark ? 0.24 : 0.13),
          borderRadius: BorderRadius.circular(size * 0.34),
        ),
        child: SizedBox.square(
          dimension: size,
          child: Icon(
            icon,
            size: size * 0.52,
            color: readableOn(context, color),
          ),
        ),
      ),
    );
  }
}

/// [color] adjusted until it can be told apart from the card behind it.
///
/// Users and presets pick any colour; a dark purple disappears on a dark
/// card and a pale yellow on a white one (WCAG 1.4.11 asks for 3:1).
Color readableOn(BuildContext context, Color color) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  final cached = (dark ? _onDark : _onLight)[color];
  if (cached != null) {
    return cached;
  }
  final background = dark ? 0.013 : 1.0; // luminance of the card surface
  final hsl = HSLColor.fromColor(color);
  var result = hsl;
  double contrast(HSLColor value) {
    final luminance = value.toColor().computeLuminance();
    final lighter = luminance > background ? luminance : background;
    final darker = luminance > background ? background : luminance;
    return (lighter + 0.05) / (darker + 0.05);
  }

  while (contrast(result) < 3.4 &&
      (dark ? result.lightness < 0.95 : result.lightness > 0.05)) {
    result = result.withLightness(result.lightness + (dark ? 0.03 : -0.03));
  }
  final readable = result.toColor();
  (dark ? _onDark : _onLight)[color] = readable;
  return readable;
}

final _onLight = <Color, Color>{};
final _onDark = <Color, Color>{};
