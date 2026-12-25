import 'package:flutter/material.dart';

/// The brand's own colours (docs/evolution/UI_UX_AUDIT_AND_REDESIGN.md).
///
/// Deep teal carries the brand and the main action; warm sand marks what is
/// special (progress, streaks). Income, spending and warnings live in
/// `MasrofyThemeExtension`, because there colour has a meaning.
abstract final class AppPalette {
  static const teal900 = Color(0xFF00343A);
  static const teal800 = Color(0xFF004B53);
  static const teal700 = Color(0xFF00606A);
  static const teal600 = Color(0xFF086C75);
  static const teal200 = Color(0xFF86D9DC);
  static const teal100 = Color(0xFFCFECEC);

  static const sand200 = Color(0xFFF8DFA6);
  static const sand300 = Color(0xFFF2CD7D);
  static const sand100 = Color(0xFFFBEACB);
  static const sand800 = Color(0xFF6B4A00);

  static const light = ColorScheme(
    brightness: Brightness.light,
    primary: teal700,
    onPrimary: Colors.white,
    primaryContainer: teal100,
    onPrimaryContainer: teal900,
    secondary: sand800,
    onSecondary: Colors.white,
    secondaryContainer: sand100,
    onSecondaryContainer: Color(0xFF3A2800),
    tertiary: Color(0xFF3D5A80),
    onTertiary: Colors.white,
    tertiaryContainer: Color(0xFFDCE7F5),
    onTertiaryContainer: Color(0xFF122B47),
    error: Color(0xFFB3261E),
    onError: Colors.white,
    errorContainer: Color(0xFFFCE4E1),
    onErrorContainer: Color(0xFF601410),
    surface: Color(0xFFF3F6F5),
    onSurface: Color(0xFF13201F),
    onSurfaceVariant: Color(0xFF4A5857),
    surfaceDim: Color(0xFFDCE3E1),
    surfaceBright: Color(0xFFFFFFFF),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFFFFFFF),
    surfaceContainer: Color(0xFFFAFCFB),
    surfaceContainerHigh: Color(0xFFE9EFED),
    surfaceContainerHighest: Color(0xFFE0E8E6),
    outline: Color(0xFF6C7B79),
    outlineVariant: Color(0xFFCCD7D5),
    inverseSurface: Color(0xFF233130),
    onInverseSurface: Color(0xFFEDF3F2),
    inversePrimary: teal200,
    surfaceTint: Colors.transparent,
    shadow: Colors.black,
    scrim: Colors.black,
  );

  static const dark = ColorScheme(
    brightness: Brightness.dark,
    primary: teal200,
    onPrimary: teal900,
    primaryContainer: Color(0xFF124A50),
    onPrimaryContainer: teal100,
    secondary: sand300,
    onSecondary: Color(0xFF3A2800),
    secondaryContainer: Color(0xFF453615),
    onSecondaryContainer: sand100,
    tertiary: Color(0xFFABC7E8),
    onTertiary: Color(0xFF122B47),
    tertiaryContainer: Color(0xFF26405F),
    onTertiaryContainer: Color(0xFFDCE7F5),
    error: Color(0xFFF2B8B5),
    onError: Color(0xFF601410),
    errorContainer: Color(0xFF5C2320),
    onErrorContainer: Color(0xFFFCE4E1),
    surface: Color(0xFF0D1414),
    onSurface: Color(0xFFE4EDEB),
    onSurfaceVariant: Color(0xFFA9B9B7),
    surfaceDim: Color(0xFF0D1414),
    surfaceBright: Color(0xFF2E3D3C),
    surfaceContainerLowest: Color(0xFF080E0E),
    surfaceContainerLow: Color(0xFF162120),
    surfaceContainer: Color(0xFF131C1C),
    surfaceContainerHigh: Color(0xFF223030),
    surfaceContainerHighest: Color(0xFF2C3B3B),
    outline: Color(0xFF82928F),
    outlineVariant: Color(0xFF344342),
    inverseSurface: Color(0xFFE4EDEB),
    onInverseSurface: Color(0xFF1C2827),
    inversePrimary: teal700,
    surfaceTint: Colors.transparent,
    shadow: Colors.black,
    scrim: Colors.black,
  );
}
