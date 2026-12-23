import 'package:equatable/equatable.dart';
import 'package:hive_ce/hive.dart';

class FeedbackSettings extends Equatable {
  const FeedbackSettings({this.sounds = true, this.haptics = true});

  final bool sounds;
  final bool haptics;

  FeedbackSettings copyWith({bool? sounds, bool? haptics}) => FeedbackSettings(
    sounds: sounds ?? this.sounds,
    haptics: haptics ?? this.haptics,
  );

  @override
  List<Object?> get props => [sounds, haptics];
}

/// Device-local sound and vibration preferences. Not part of backups: they
/// describe how this phone should behave, not the user's data.
abstract interface class FeedbackSettingsStore {
  FeedbackSettings get feedback;

  Future<void> saveFeedback(FeedbackSettings settings);
}

class HiveFeedbackSettingsStore implements FeedbackSettingsStore {
  HiveFeedbackSettingsStore(this._box);

  static const _soundsKey = 'feedbackSounds';
  static const _hapticsKey = 'feedbackHaptics';

  final Box<String> _box;

  // On unless the user turned it off.
  @override
  FeedbackSettings get feedback => FeedbackSettings(
    sounds: _box.get(_soundsKey) != 'false',
    haptics: _box.get(_hapticsKey) != 'false',
  );

  @override
  Future<void> saveFeedback(FeedbackSettings settings) => _box.putAll({
    _soundsKey: settings.sounds.toString(),
    _hapticsKey: settings.haptics.toString(),
  });
}

class InMemoryFeedbackSettingsStore implements FeedbackSettingsStore {
  InMemoryFeedbackSettingsStore([this.feedback = const FeedbackSettings()]);

  @override
  FeedbackSettings feedback;

  @override
  Future<void> saveFeedback(FeedbackSettings settings) async =>
      feedback = settings;
}
