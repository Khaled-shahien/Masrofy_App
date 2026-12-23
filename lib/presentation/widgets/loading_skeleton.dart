import 'package:flutter/material.dart';

import '../../core/theme/app_design_tokens.dart';
import '../../l10n/generated/app_localizations.dart';

/// Placeholder rows while a screen's first data loads.
///
/// A soft highlight sweeps across the rows; it stays still when the system
/// asks for reduced motion.
class LoadingSkeleton extends StatefulWidget {
  const LoadingSkeleton({this.itemCount = 4, super.key});

  final int itemCount;

  @override
  State<LoadingSkeleton> createState() => _LoadingSkeletonState();
}

class _LoadingSkeletonState extends State<LoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _sweep.stop();
    } else if (!_sweep.isAnimating) {
      _sweep.repeat();
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final rows = _SkeletonRows(itemCount: widget.itemCount);
    return Semantics(
      label: AppLocalizations.of(context).commonPleaseWait,
      liveRegion: true,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _sweep,
            child: rows,
            builder: (context, child) {
              if (!_sweep.isAnimating) {
                return child!;
              }
              // From just outside one edge to just outside the other, in
              // reading direction.
              final position = _sweep.value * 4 - 2;
              final x = rtl ? -position : position;
              return ShaderMask(
                blendMode: BlendMode.srcATop,
                shaderCallback: LinearGradient(
                  begin: Alignment(x - 1, 0),
                  end: Alignment(x + 1, 0),
                  colors: [
                    scheme.surface.withValues(alpha: 0),
                    scheme.surface.withValues(alpha: 0.55),
                    scheme.surface.withValues(alpha: 0),
                  ],
                ).createShader,
                child: child,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SkeletonRows extends StatelessWidget {
  const _SkeletonRows({required this.itemCount});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final block = scheme.surfaceContainerHigh;
    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = responsivePagePadding(constraints);
        return ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          padding: padding.copyWith(top: AppSpacing.md),
          itemCount: itemCount,
          separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) => DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: AppRadii.card,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  // Flexible so the placeholder never overflows in very
                  // narrow layouts.
                  Flexible(
                    child: _SkeletonBlock(
                      width: 48,
                      height: 48,
                      color: block,
                      radius: AppRadii.pill,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SkeletonBlock(height: 16, color: block),
                        const SizedBox(height: AppSpacing.xs),
                        FractionallySizedBox(
                          widthFactor: 0.55,
                          alignment: AlignmentDirectional.centerStart,
                          child: _SkeletonBlock(height: 12, color: block),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({
    required this.height,
    required this.color,
    this.width = double.infinity,
    this.radius,
  });

  final double width;
  final double height;
  final Color color;
  final BorderRadius? radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius ?? BorderRadius.circular(AppRadii.sm),
      ),
    );
  }
}
