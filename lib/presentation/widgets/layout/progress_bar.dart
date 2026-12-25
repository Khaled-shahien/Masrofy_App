import 'package:flutter/material.dart';

import '../../../core/theme/app_design_tokens.dart';

/// A rounded bar that grows to [value] (0–1); decorative for screen readers,
/// so the caller states the figure in words.
class ProgressBar extends StatelessWidget {
  const ProgressBar({
    required this.value,
    required this.color,
    this.trackColor,
    this.height = 8,
    super.key,
  });

  final double value;
  final Color color;
  final Color? trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final target = value.isFinite ? value.clamp(0.0, 1.0) : 0.0;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: target, end: target),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppDurations.emphasized,
        curve: AppCurves.standard,
        builder: (context, shown, _) => LinearProgressIndicator(
          value: shown,
          minHeight: height,
          color: color,
          backgroundColor:
              trackColor ??
              Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: AppRadii.pill,
        ),
      ),
    );
  }
}
