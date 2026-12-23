import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Plays a short interface sound by asset name.
abstract interface class SoundPlayer {
  Future<void> play(String name);
}

/// Native playback (`MainActivity.kt`, `AppDelegate.swift`).
///
/// The hosts play these as *interface* sounds: they follow the system volume
/// and silent mode, and never take audio focus, so the user's music or call
/// is not interrupted. That is also why no audio package is used.
class MethodChannelSoundPlayer implements SoundPlayer {
  const MethodChannelSoundPlayer({
    MethodChannel channel = const MethodChannel(channelName),
    TargetPlatform? platform,
  }) : _channel = channel,
       _platform = platform;

  static const channelName = 'masrofy/ui_sounds';

  final MethodChannel _channel;
  final TargetPlatform? _platform;

  @override
  Future<void> play(String name) async {
    final platform = _platform ?? defaultTargetPlatform;
    if (kIsWeb ||
        (platform != TargetPlatform.android &&
            platform != TargetPlatform.iOS)) {
      return;
    }
    await _channel.invokeMethod<void>('play', {
      'name': name,
      'asset': 'assets/sounds/$name.wav',
    });
  }
}

class SilentSoundPlayer implements SoundPlayer {
  const SilentSoundPlayer();

  @override
  Future<void> play(String name) async {}
}
