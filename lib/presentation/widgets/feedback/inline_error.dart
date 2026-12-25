import 'package:flutter/material.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/theme/app_design_tokens.dart';

/// Error text inside a sheet or dialog.
///
/// Snackbars belong to the page underneath, so a modal sheet covers them:
/// a failed save looked as if nothing had happened. Read out when it appears.
class InlineError extends StatefulWidget {
  const InlineError(this.message, {super.key});

  /// `null` collapses the banner.
  final String? message;

  @override
  State<InlineError> createState() => _InlineErrorState();
}

class _InlineErrorState extends State<InlineError> {
  @override
  void didUpdateWidget(InlineError oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.message != null && widget.message != oldWidget.message) {
      AppFeedback.instance.play(FeedbackCue.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final message = widget.message;
    return AnimatedSize(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppDurations.fast,
      curve: AppCurves.standard,
      alignment: Alignment.topCenter,
      child: message == null
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Container(
                key: const ValueKey('inline-error'),
                width: double.infinity,
                margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: AppRadii.control,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: AppIconSizes.sm,
                      color: scheme.onErrorContainer,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        message,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: scheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
