import 'package:flutter/material.dart';

/// One type scale for both languages.
///
/// The bundled Noto fonts give every phone the same Arabic and Latin shapes.
/// They come in regular and bold, so the scale uses only those two weights;
/// anything between would be rounded to one of them.
abstract final class AppTypography {
  static const fontFamily = 'NotoSans';
  static const fontFamilyFallback = ['NotoSansArabic'];

  /// Digits of equal width, so amounts line up and do not jump while they
  /// count.
  static const figures = [FontFeature.tabularFigures()];

  static TextTheme build(ColorScheme colors) {
    TextStyle style(
      double size,
      double height, {
      bool bold = false,
      Color? color,
    }) => TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: size,
      height: height,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      letterSpacing: 0,
      color: color ?? colors.onSurface,
      fontFeatures: bold ? figures : null,
    );

    return TextTheme(
      displayLarge: style(52, 1.15, bold: true),
      displayMedium: style(44, 1.15, bold: true),
      displaySmall: style(38, 1.2, bold: true),
      headlineLarge: style(32, 1.25, bold: true),
      headlineMedium: style(28, 1.25, bold: true),
      headlineSmall: style(24, 1.3, bold: true),
      titleLarge: style(20, 1.35, bold: true),
      titleMedium: style(16, 1.4, bold: true),
      titleSmall: style(14, 1.4, bold: true),
      bodyLarge: style(16, 1.5),
      bodyMedium: style(14, 1.5),
      bodySmall: style(12.5, 1.45, color: colors.onSurfaceVariant),
      labelLarge: style(14, 1.3, bold: true, color: colors.onSurfaceVariant),
      labelMedium: style(12, 1.3, bold: true, color: colors.onSurfaceVariant),
      labelSmall: style(11, 1.3, bold: true, color: colors.onSurfaceVariant),
    );
  }
}
