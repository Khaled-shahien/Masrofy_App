import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../diagnostics/app_logger.dart';

/// What a launcher shortcut or the home-screen widget asks for.
enum LauncherQuickAdd { expense, income }

/// The app's presence on the phone's home screen: shortcuts on its icon and
/// the quick-add widget. Neither ever shows an amount, since a home screen
/// is outside the app lock.
abstract interface class LauncherQuickAddService {
  /// Calls [onRequest] for the request that started the app, if any, and for
  /// every later one.
  Future<void> start(void Function(LauncherQuickAdd request) onRequest);

  /// Sets the shortcuts on the app icon, in the app's own language.
  Future<void> setShortcuts(Map<LauncherQuickAdd, String> labels);
}

/// Android implementation backed by `MainActivity.kt`; does nothing on other
/// platforms.
class MethodChannelLauncherQuickAddService implements LauncherQuickAddService {
  MethodChannelLauncherQuickAddService({
    MethodChannel channel = const MethodChannel(channelName),
    TargetPlatform? platform,
  }) : _channel = channel,
       _platform = platform;

  static const channelName = 'masrofy/quick_add';

  final MethodChannel _channel;
  final TargetPlatform? _platform;
  Map<LauncherQuickAdd, String>? _labels;

  bool get _supported =>
      !kIsWeb && (_platform ?? defaultTargetPlatform) == TargetPlatform.android;

  @override
  Future<void> start(void Function(LauncherQuickAdd request) onRequest) async {
    if (!_supported) {
      return;
    }
    void deliver(Object? name) {
      // Another app can send any text, so only known names count.
      final request = LauncherQuickAdd.values.asNameMap()[name];
      if (request != null) {
        onRequest(request);
      }
    }

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'quickAdd') {
        deliver(call.arguments);
      }
    });
    await _guard(
      () async => deliver(await _channel.invokeMethod<String>('takePending')),
    );
  }

  @override
  Future<void> setShortcuts(Map<LauncherQuickAdd, String> labels) async {
    if (!_supported || mapEquals(labels, _labels)) {
      return;
    }
    _labels = Map.of(labels);
    await _guard(
      () => _channel.invokeMethod<void>('setShortcuts', [
        for (final MapEntry(:key, :value) in labels.entries)
          {'mode': key.name, 'label': value},
      ]),
    );
  }

  /// A convenience must never stop the app: failures are only logged.
  Future<void> _guard(Future<void> Function() call) async {
    try {
      await call();
    } on MissingPluginException {
      // No native host: tests and previews.
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('launcher', error, stackTrace: stackTrace);
    }
  }
}
