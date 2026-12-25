import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_design_tokens.dart';

/// A titled card around a chart.
class ChartCard extends StatelessWidget {
  const ChartCard({
    required this.title,
    required this.semanticsLabel,
    required this.child,
    super.key,
  });

  final String title;

  /// The chart in words: a screen reader cannot read drawn shapes.
  final String semanticsLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Semantics(
              label: semanticsLabel,
              child: ExcludeSemantics(child: child),
            ),
          ],
        ),
      ),
    );
  }
}

/// The next round step (1, 2, 2.5 or 5 × 10ⁿ), so axes read 5K, 10K, 15K
/// instead of 4.67K, 9.33K.
double niceTick(double raw) {
  if (raw <= 0) {
    return 1;
  }
  final power = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  for (final step in const [1.0, 2.0, 2.5, 5.0]) {
    if (raw <= step * power) {
      return step * power;
    }
  }
  return 10 * power;
}

/// How long a chart takes to change; none with reduced motion.
Duration chartDuration(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : AppDurations.standard;
