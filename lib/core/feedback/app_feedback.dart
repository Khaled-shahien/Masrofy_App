import 'dart:async';

import 'package:flutter/services.dart';

import '../diagnostics/app_logger.dart';
import 'feedback_settings_store.dart';
import 'sound_player.dart';

/// What happened, not how it feels: [AppFeedback] maps each cue to a haptic
/// and (for outcomes only) a short sound.
enum FeedbackCue {
  /// A choice changed (tab, segment, chip). Haptic only.
  selection,

  /// A record was saved.
  success,

  /// A goal was reached or a debt settled.
  celebration,

  /// A record was deleted.
  removal,

  /// An action was refused or failed.
  error;

  /// Asset name in `assets/sounds/`; `null` for silent cues. Must match the
  /// names the native hosts load.
  String? get soundName => switch (this) {
    FeedbackCue.selection => null,
    FeedbackCue.success => 'success',
    FeedbackCue.celebration => 'celebration',
    FeedbackCue.removal => 'removal',
    FeedbackCue.error => 'error',
  };
}

/// Single entry point for haptics and interface sounds.
///
/// Feedback is decoration: it never throws, never delays the action it
/// accompanies, and always follows the user's device-local settings.
class AppFeedback {
  AppFeedback({
    required FeedbackSettingsStore settings,
    required SoundPlayer sounds,
    Future<void> Function(FeedbackCue cue)? haptic,
  }) : _settings = settings,
       _sounds = sounds,
       _haptic = haptic ?? _platformHaptic;

  /// Used by widgets. Silent until startup installs the real one, so tests
  /// and previews need no setup.
  static AppFeedback instance = AppFeedback.silent();

  AppFeedback.silent()
    : this(
        settings: InMemoryFeedbackSettingsStore(
          const FeedbackSettings(sounds: false, haptics: false),
        ),
        sounds: const SilentSoundPlayer(),
      );

  final FeedbackSettingsStore _settings;
  final SoundPlayer _sounds;
  final Future<void> Function(FeedbackCue cue) _haptic;

  /// Fire and forget.
  void play(FeedbackCue cue) {
    final settings = _settings.feedback;
    if (settings.haptics) {
      unawaited(_guard(() => _haptic(cue)));
    }
    final sound = cue.soundName;
    if (settings.sounds && sound != null) {
      unawaited(_guard(() => _sounds.play(sound)));
    }
  }

  static Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('feedback', error, stackTrace: stackTrace);
    }
  }

  static Future<void> _platformHaptic(FeedbackCue cue) => switch (cue) {
    FeedbackCue.selection => HapticFeedback.selectionClick(),
    FeedbackCue.success => HapticFeedback.lightImpact(),
    FeedbackCue.celebration => HapticFeedback.mediumImpact(),
    FeedbackCue.removal => HapticFeedback.mediumImpact(),
    FeedbackCue.error => HapticFeedback.heavyImpact(),
  };
}
