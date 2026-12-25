import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Rounded border for filled fields whose floating label stays inside the
/// fill. [OutlineInputBorder] moves the label onto the edge and cuts a gap
/// there, which only suits fields without a fill.
class SoftFieldBorder extends OutlineInputBorder {
  const SoftFieldBorder({
    required super.borderRadius,
    super.borderSide = BorderSide.none,
  });

  @override
  bool get isOutline => false;

  @override
  SoftFieldBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) => SoftFieldBorder(
    borderSide: borderSide ?? this.borderSide,
    borderRadius: borderRadius ?? this.borderRadius,
  );

  @override
  SoftFieldBorder scale(double t) => SoftFieldBorder(
    borderSide: borderSide.scale(t),
    borderRadius: borderRadius * t,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) =>
      a is SoftFieldBorder ? _lerp(a, this, t) : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) =>
      b is SoftFieldBorder ? _lerp(this, b, t) : super.lerpTo(b, t);

  static SoftFieldBorder _lerp(SoftFieldBorder a, SoftFieldBorder b, double t) {
    final color = Color.lerp(a.borderSide.color, b.borderSide.color, t)!;
    return SoftFieldBorder(
      borderRadius: BorderRadius.lerp(a.borderRadius, b.borderRadius, t)!,
      // BorderSide.none is black with no width: fade in from the other
      // side's colour instead of from black.
      borderSide: BorderSide(
        color: a.borderSide.style == BorderStyle.none
            ? b.borderSide.color
            : b.borderSide.style == BorderStyle.none
            ? a.borderSide.color
            : color,
        width: lerpDouble(a.borderSide.width, b.borderSide.width, t)!,
      ),
    );
  }

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    if (borderSide.style != BorderStyle.none && borderSide.width > 0) {
      super.paint(canvas, rect, textDirection: textDirection);
    }
  }
}
