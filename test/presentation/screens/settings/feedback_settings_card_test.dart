import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/feedback/app_feedback.dart';
import 'package:masrofy/core/feedback/feedback_settings_store.dart';
import 'package:masrofy/core/feedback/sound_player.dart';
import 'package:masrofy/l10n/generated/app_localizations.dart';
import 'package:masrofy/presentation/screens/settings/feedback_settings_card.dart';

void main() {
  testWidgets('switches are saved; only turning one on plays a sample', (
    tester,
  ) async {
    final store = InMemoryFeedbackSettingsStore(
      const FeedbackSettings(sounds: false, haptics: false),
    );
    final sounds = _RecordingPlayer();
    final haptics = <FeedbackCue>[];
    final original = AppFeedback.instance;
    addTearDown(() => AppFeedback.instance = original);
    AppFeedback.instance = AppFeedback(
      settings: store,
      sounds: sounds,
      haptic: (cue) async => haptics.add(cue),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: FeedbackSettingsCard(store: store)),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('feedback-sounds-switch')));
    await tester.pumpAndSettle();
    expect(store.feedback.sounds, isTrue);
    expect(store.feedback.haptics, isFalse);
    expect(sounds.played, ['success']);
    expect(haptics, isEmpty);

    await tester.tap(find.byKey(const ValueKey('feedback-sounds-switch')));
    await tester.pumpAndSettle();
    expect(store.feedback.sounds, isFalse);
    expect(sounds.played, hasLength(1));
  });
}

class _RecordingPlayer implements SoundPlayer {
  final played = <String>[];

  @override
  Future<void> play(String name) async => played.add(name);
}
