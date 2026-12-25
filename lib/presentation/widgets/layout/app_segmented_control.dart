import 'package:flutter/material.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';

/// One choice of an [AppSegmentedControl].
class AppSegment<T> {
  const AppSegment({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// Two to four exclusive choices on one track with a sliding thumb.
///
/// Labels shrink before they break, so long translations and large text
/// stay on one line. Each segment is a 48 dp target.
class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({
    required this.segments,
    required this.selected,
    required this.onChanged,
    super.key,
  }) : assert(segments.length > 1, 'One choice is not a choice.');

  final List<AppSegment<T>> segments;
  final T selected;

  /// Null disables the control.
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    final dark = scheme.brightness == Brightness.dark;
    final index = segments.indexWhere((s) => s.value == selected);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppDurations.standard;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppRadii.control,
      ),
      child: Stack(
        children: [
          if (index >= 0)
            Positioned.fill(
              child: AnimatedAlign(
                duration: duration,
                curve: AppCurves.standard,
                alignment: AlignmentDirectional(
                  index * 2 / (segments.length - 1) - 1,
                  0,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / segments.length,
                  heightFactor: 1,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xxs),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: dark
                            ? scheme.primaryContainer
                            : colors.elevatedSurface,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppRadii.sm),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: scheme.shadow.withValues(alpha: 0.08),
                            blurRadius: 6,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Row(
            children: [
              for (final (i, segment) in segments.indexed)
                Expanded(
                  child: _Segment(
                    segment: segment,
                    selected: i == index,
                    onTap: onChanged == null
                        ? null
                        : () {
                            if (i != index) {
                              AppFeedback.instance.play(FeedbackCue.selection);
                              onChanged(segment.value);
                            }
                          },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Segment<T> extends StatelessWidget {
  const _Segment({
    required this.segment,
    required this.selected,
    required this.onTap,
  });

  final AppSegment<T> segment;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected
        ? scheme.brightness == Brightness.dark
              ? scheme.onPrimaryContainer
              : scheme.primary
        : scheme.onSurfaceVariant;
    final icon = segment.icon;
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        borderRadius: AppRadii.control,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xs,
            ),
            child: Center(
              heightFactor: 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: AppIconSizes.sm, color: color),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                    Text(
                      segment.label,
                      maxLines: 1,
                      style: Theme.of(
                        context,
                      ).textTheme.labelLarge?.copyWith(color: color),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
