import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/feedback/feedback_settings_store.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Switches for interface sounds and vibration. Turning one on plays a
/// sample, so the choice can be judged right away.
class FeedbackSettingsCard extends StatefulWidget {
  const FeedbackSettingsCard({required this.store, super.key});

  final FeedbackSettingsStore store;

  @override
  State<FeedbackSettingsCard> createState() => _FeedbackSettingsCardState();
}

class _FeedbackSettingsCardState extends State<FeedbackSettingsCard> {
  late FeedbackSettings _settings = widget.store.feedback;

  Future<void> _save(
    FeedbackSettings settings, {
    required bool preview,
  }) async {
    setState(() => _settings = settings);
    await widget.store.saveFeedback(settings);
    if (preview) {
      AppFeedback.instance.play(FeedbackCue.success);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Material(
      type: MaterialType.transparency,
      child: Column(
        children: [
          SwitchListTile(
            key: const ValueKey('feedback-sounds-switch'),
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.volume_up_outlined),
            title: Text(l10n.feedbackSoundsTitle),
            subtitle: Text(l10n.feedbackSoundsSubtitle),
            value: _settings.sounds,
            onChanged: (value) => unawaited(
              _save(_settings.copyWith(sounds: value), preview: value),
            ),
          ),
          SwitchListTile(
            key: const ValueKey('feedback-haptics-switch'),
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.vibration),
            title: Text(l10n.feedbackHapticsTitle),
            subtitle: Text(l10n.feedbackHapticsSubtitle),
            value: _settings.haptics,
            onChanged: (value) => unawaited(
              _save(_settings.copyWith(haptics: value), preview: value),
            ),
          ),
        ],
      ),
    );
  }
}
