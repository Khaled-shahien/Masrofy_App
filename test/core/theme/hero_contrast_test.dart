import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/theme/app_theme.dart';
import 'package:masrofy/core/theme/masrofy_theme_extension.dart';

double _contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    test('text on the hero card reads on its whole gradient ($name)', () {
      final colors = theme.extension<MasrofyThemeExtension>()!;
      for (final surface in [colors.heroStart, colors.heroEnd]) {
        for (final text in [
          colors.onHero,
          colors.onHeroMuted,
          colors.heroAccent,
        ]) {
          expect(
            _contrast(text, surface),
            greaterThanOrEqualTo(4.5),
            reason: '$text on $surface',
          );
        }
      }
    });
  }
}
