import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Controls OS-level protection of the app's window contents.
///
/// On Android this toggles `FLAG_SECURE`, which hides the window from the
/// recent-apps thumbnail, screenshots and screen recording. Other platforms
/// rely on the in-app privacy cover shown by `AppLockGate`.
abstract interface class ScreenPrivacyService {
  Future<void> setSecure(bool secure);
}

/// Platform-channel implementation backed by `MainActivity.kt`.
class MethodChannelScreenPrivacyService implements ScreenPrivacyService {
  const MethodChannelScreenPrivacyService({
    MethodChannel channel = const MethodChannel(channelName),
    TargetPlatform? platform,
  }) : _channel = channel,
       _platform = platform;

  static const channelName = 'masrofy/screen_privacy';

  final MethodChannel _channel;
  final TargetPlatform? _platform;

  @override
  Future<void> setSecure(bool secure) async {
    if (kIsWeb ||
        (_platform ?? defaultTargetPlatform) != TargetPlatform.android) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('setSecure', {'secure': secure});
    } on Object {
      // Best effort: without the native host (tests, previews) or on a
      // platform error, the in-app privacy cover still protects the content.
    }
  }
}

/// Records requests; used by tests and previews.
class InMemoryScreenPrivacyService implements ScreenPrivacyService {
  final List<bool> requests = <bool>[];

  bool? get isSecure => requests.isEmpty ? null : requests.last;

  @override
  Future<void> setSecure(bool secure) async {
    requests.add(secure);
  }
}
