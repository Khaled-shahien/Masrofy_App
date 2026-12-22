import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/text/localized_digits.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../l10n/generated/app_localizations.dart';

/// One stop of the tour. With a [target], that widget is highlighted;
/// without one, the card is centred (welcome and closing steps).
class GuidedTourStep {
  const GuidedTourStep({
    required this.title,
    required this.body,
    this.target,
    this.fallbackTarget,
    this.icon,
  });

  final GlobalKey? target;

  /// Highlighted when [target] is not on screen (e.g. the navigation rail
  /// on wide layouts instead of one bottom-bar item).
  final GlobalKey? fallbackTarget;
  final String title;
  final String body;
  final IconData? icon;
}

/// Shows [steps] over the current screen. Steps whose target is not on
/// screen (for example a layout without that control) are skipped.
/// Returns when the user finishes or skips.
Future<void> showGuidedTour(BuildContext context, List<GuidedTourStep> steps) {
  final visible = [
    for (final step in steps)
      if (step.target == null || _targetRect(step) != null) step,
  ];
  if (visible.isEmpty) {
    return Future.value();
  }
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      fullscreenDialog: true,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppDurations.standard,
      pageBuilder: (_, _, _) => _GuidedTourView(steps: visible),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

/// Smallest height worth placing the card in, above or below a highlight.
const _minCardSpace = 220.0;

Rect? _targetRect(GuidedTourStep step) {
  final target = step.target;
  if (target == null) {
    return null;
  }
  final fallback = step.fallbackTarget;
  return _rectOf(target) ?? (fallback == null ? null : _rectOf(fallback));
}

Rect? _rectOf(GlobalKey key) {
  final box = key.currentContext?.findRenderObject();
  if (box is! RenderBox || !box.hasSize || !box.attached) {
    return null;
  }
  return box.localToGlobal(Offset.zero) & box.size;
}

class _GuidedTourView extends StatefulWidget {
  const _GuidedTourView({required this.steps});

  final List<GuidedTourStep> steps;

  @override
  State<_GuidedTourView> createState() => _GuidedTourViewState();
}

class _GuidedTourViewState extends State<_GuidedTourView> {
  var _index = 0;

  GuidedTourStep get _step => widget.steps[_index];
  bool get _isLast => _index == widget.steps.length - 1;

  void _next() {
    if (_isLast) {
      Navigator.of(context).pop();
    } else {
      setState(() => _index++);
    }
  }

  void _back() {
    if (_index > 0) {
      setState(() => _index--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final target = _targetRect(_step);
    final hole = target?.inflate(6);
    final duration = reduceMotion ? Duration.zero : AppDurations.standard;
    final screen = media.size;

    // The card goes on the side of the highlight with more room; when
    // neither side has enough (a tall rail), it is centred over the screen
    // and the highlight stays visible around it.
    final spaceAbove = hole == null ? 0.0 : hole.top - media.padding.top;
    final spaceBelow = hole == null
        ? 0.0
        : screen.height - hole.bottom - media.padding.bottom;
    final below = spaceBelow >= spaceAbove;
    final besideHole =
        hole != null && math.max(spaceAbove, spaceBelow) >= _minCardSpace;
    final card = _TourCard(
      step: _step,
      index: _index,
      count: widget.steps.length,
      isLast: _isLast,
      onNext: _next,
      onBack: _index > 0 ? _back : null,
      onSkip: () => Navigator.of(context).pop(),
    );

    return PopScope(
      // Back closes the tour, like "Skip".
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // Tapping the highlighted control just advances: the
                  // tour never triggers app actions.
                  onTap: _next,
                  child: hole == null
                      ? CustomPaint(
                          painter: _ScrimPainter(
                            hole: null,
                            color: Colors.black.withValues(alpha: 0.62),
                            ring: Theme.of(
                              context,
                            ).colorScheme.primaryContainer,
                          ),
                        )
                      : TweenAnimationBuilder<Rect?>(
                          tween: RectTween(begin: hole, end: hole),
                          duration: duration,
                          curve: AppCurves.standard,
                          builder: (context, rect, _) => CustomPaint(
                            painter: _ScrimPainter(
                              hole: rect,
                              color: Colors.black.withValues(alpha: 0.62),
                              ring: Theme.of(
                                context,
                              ).colorScheme.primaryContainer,
                            ),
                          ),
                        ),
                ),
              ),
            ),
            // The card gets the free space above or below the highlight
            // (all of it when nothing is highlighted) and scrolls inside
            // it, so large text never overflows.
            Positioned(
              left: AppSpacing.md,
              right: AppSpacing.md,
              top: besideHole && below
                  ? hole.bottom + AppSpacing.md
                  : media.padding.top + AppSpacing.md,
              bottom: besideHole && !below
                  ? screen.height - hole.top + AppSpacing.md
                  : media.padding.bottom + AppSpacing.md,
              child: Align(
                alignment: !besideHole
                    ? Alignment.center
                    : below
                    ? Alignment.topCenter
                    : Alignment.bottomCenter,
                child: card,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TourCard extends StatelessWidget {
  const _TourCard({
    required this.step,
    required this.index,
    required this.count,
    required this.isLast,
    required this.onNext,
    required this.onBack,
    required this.onSkip,
  });

  final GuidedTourStep step;
  final int index;
  final int count;
  final bool isLast;
  final VoidCallback onNext;
  final VoidCallback? onBack;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Semantics(
        // Read as a dialog; each step is announced when it changes.
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: l10n.tourSemanticsLabel,
        child: Card(
          key: const ValueKey('guided-tour-card'),
          elevation: 8,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            // Text scrolls; the buttons always stay visible.
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            if (step.icon != null) ...[
                              Icon(step.icon, color: theme.colorScheme.primary),
                              const SizedBox(width: AppSpacing.xs),
                            ],
                            Expanded(
                              child: Semantics(
                                liveRegion: true,
                                header: true,
                                child: Text(
                                  step.title,
                                  key: const ValueKey('guided-tour-title'),
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                            ),
                            Text(
                              l10n.digits(l10n.tourProgress(index + 1, count)),
                              style: theme.textTheme.labelMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(step.body, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (!isLast)
                      TextButton(
                        key: const ValueKey('guided-tour-skip'),
                        onPressed: onSkip,
                        child: Text(l10n.tourSkip),
                      ),
                    if (onBack != null)
                      OutlinedButton(
                        key: const ValueKey('guided-tour-back'),
                        onPressed: onBack,
                        child: Text(l10n.tourBack),
                      ),
                    FilledButton(
                      key: const ValueKey('guided-tour-next'),
                      autofocus: true,
                      onPressed: onNext,
                      child: Text(isLast ? l10n.tourDone : l10n.tourNext),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScrimPainter extends CustomPainter {
  _ScrimPainter({required this.hole, required this.color, required this.ring});

  final Rect? hole;
  final Color color;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final scrim = Path()..addRect(Offset.zero & size);
    final rect = hole;
    if (rect == null) {
      canvas.drawPath(scrim, Paint()..color = color);
      return;
    }
    final rounded = RRect.fromRectAndRadius(
      rect,
      Radius.circular(math.min(rect.shortestSide / 2, 20)),
    );
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        scrim,
        Path()..addRRect(rounded),
      ),
      Paint()..color = color,
    );
    canvas.drawRRect(
      rounded,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_ScrimPainter old) =>
      old.hole != hole || old.color != color || old.ring != ring;
}
