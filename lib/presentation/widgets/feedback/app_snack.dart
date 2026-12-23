import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Shows [message], replacing any snackbar still on screen, with the
/// matching feedback [cue].
///
/// Always closes by itself: Flutter keeps a snackbar that has an action open
/// forever unless `persist` is false, which left "Undo" covering the add
/// button until it was dismissed by hand.
void showAppSnack(
  BuildContext context,
  String message, {
  FutureOr<void> Function()? onUndo,
  FeedbackCue? cue,
}) => showAppSnackOn(
  ScaffoldMessenger.of(context),
  AppLocalizations.of(context),
  message,
  onUndo: onUndo,
  cue: cue,
);

/// Same, for callers whose context may be gone after an `await`.
void showAppSnackOn(
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  String message, {
  FutureOr<void> Function()? onUndo,
  FeedbackCue? cue,
}) {
  if (cue != null) {
    AppFeedback.instance.play(cue);
  }
  if (!messenger.mounted) {
    return;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        persist: false,
        duration: onUndo == null
            ? const Duration(seconds: 4)
            : const Duration(seconds: 6),
        action: onUndo == null
            ? null
            : SnackBarAction(
                label: l10n.commonUndo,
                onPressed: () => unawaited(Future.sync(onUndo)),
              ),
      ),
    );
}
