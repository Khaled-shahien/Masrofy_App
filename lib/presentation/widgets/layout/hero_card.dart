import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';

/// The one strong surface of a screen: it holds the figure the screen is
/// about. Never put two on one screen.
///
/// The faint eight-pointed stars come from khayamiya, the Cairo tent-makers'
/// appliqué. They are decoration only and carry no information.
class HeroCard extends StatelessWidget {
  const HeroCard({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.ml),
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    final content = Padding(padding: padding, child: child);
    return Material(
      clipBehavior: Clip.antiAlias,
      borderRadius: AppRadii.sheet,
      color: colors.heroEnd,
      textStyle: text.bodyMedium?.copyWith(color: colors.onHero),
      child: Ink(
        decoration: BoxDecoration(gradient: colors.heroGradient),
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _StarLatticePainter(
                    color: colors.onHero.withValues(alpha: 0.055),
                    rtl: Directionality.of(context) == TextDirection.rtl,
                  ),
                ),
              ),
            ),
            if (onTap == null)
              content
            else
              InkWell(onTap: onTap, child: content),
          ],
        ),
      ),
    );
  }
}

/// Eight-pointed stars fading in toward the trailing edge.
class _StarLatticePainter extends CustomPainter {
  const _StarLatticePainter({required this.color, required this.rtl});

  final Color color;
  final bool rtl;

  static const _cell = 58.0;

  @override
  void paint(Canvas canvas, Size size) {
    final star = _star(_cell * 0.46);
    final rows = (size.height / _cell).ceil() + 1;
    // Only the trailing part, so text on the leading side stays clean.
    final columns = math.min(5, (size.width * 0.6 / _cell).ceil());
    for (var column = 0; column < columns; column++) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = color.withValues(alpha: color.a * (1 - column / columns));
      final fromEdge = column * _cell + _cell * 0.3;
      final x = rtl ? fromEdge : size.width - fromEdge;
      for (var row = 0; row < rows; row++) {
        final y = row * _cell + (column.isOdd ? _cell / 2 : 0);
        canvas.drawPath(star.shift(Offset(x, y)), paint);
      }
    }
  }

  /// Two overlapping squares, the classic khatam outline.
  static Path _star(double radius) {
    final path = Path();
    final inner = radius * math.cos(math.pi / 4) / math.cos(math.pi / 8);
    for (var i = 0; i < 16; i++) {
      final angle = i * math.pi / 8;
      final r = i.isEven ? radius : inner;
      final point = Offset(math.cos(angle) * r, math.sin(angle) * r);
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_StarLatticePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.rtl != rtl;
}
