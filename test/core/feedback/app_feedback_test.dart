import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/feedback/app_feedback.dart';
import 'package:masrofy/core/feedback/feedback_settings_store.dart';
import 'package:masrofy/core/feedback/sound_player.dart';

class _RecordingPlayer implements SoundPlayer {
  final played = <String>[];

  @override
  Future<void> play(String name) async => played.add(name);
}

class _BrokenPlayer implements SoundPlayer {
  @override
  Future<void> play(String name) async => throw PlatformException(code: 'x');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late InMemoryFeedbackSettingsStore settings;
  late _RecordingPlayer player;
  late List<FeedbackCue> haptics;
  late AppFeedback feedback;

  setUp(() {
    settings = InMemoryFeedbackSettingsStore();
    player = _RecordingPlayer();
    haptics = [];
    feedback = AppFeedback(
      settings: settings,
      sounds: player,
      haptic: (cue) async => haptics.add(cue),
    );
  });

  test('outcomes play a sound and a haptic, choices only a haptic', () {
    feedback
      ..play(FeedbackCue.selection)
      ..play(FeedbackCue.success)
      ..play(FeedbackCue.error);

    expect(haptics, [
      FeedbackCue.selection,
      FeedbackCue.success,
      FeedbackCue.error,
    ]);
    expect(player.played, ['success', 'error']);
  });

  test('each switch is respected on its own and at once', () async {
    await settings.saveFeedback(const FeedbackSettings(sounds: false));
    feedback.play(FeedbackCue.success);
    expect(player.played, isEmpty);
    expect(haptics, hasLength(1));

    await settings.saveFeedback(const FeedbackSettings(haptics: false));
    feedback.play(FeedbackCue.success);
    expect(player.played, ['success']);
    expect(haptics, hasLength(1));
  });

  test('a failing player never reaches the caller', () async {
    AppFeedback(
      settings: settings,
      sounds: _BrokenPlayer(),
      haptic: (_) async => throw StateError('no vibrator'),
    ).play(FeedbackCue.error);
    await pumpEventQueue();
  });

  test('every sound a cue names is bundled', () {
    for (final cue in FeedbackCue.values) {
      final name = cue.soundName;
      if (name != null) {
        expect(File('assets/sounds/$name.wav').existsSync(), isTrue);
      }
    }
  });

  test('the native player is only called on phones', () async {
    const channel = MethodChannel(MethodChannelSoundPlayer.channelName);
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return null;
          });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await const MethodChannelSoundPlayer(
      platform: TargetPlatform.windows,
    ).play('success');
    expect(calls, isEmpty);

    await const MethodChannelSoundPlayer(
      platform: TargetPlatform.android,
    ).play('success');
    expect(calls.single.method, 'play');
    expect(calls.single.arguments, {
      'name': 'success',
      'asset': 'assets/sounds/success.wav',
    });
  });
}
