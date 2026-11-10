import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app/masrofy_bootstrap_app.dart';
import 'core/diagnostics/app_logger.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _installGlobalErrorHandlers();
  usePathUrlStrategy();

  runApp(const MasrofyBootstrapApp());
}

/// Routes every uncaught error to the local diagnostics log (AUDIT M-7).
/// Exactly two hooks: framework errors and uncaught async/platform errors.
void _installGlobalErrorHandlers() {
  FlutterError.onError = (details) {
    AppLogger.instance.error(
      'flutter',
      details.exception,
      stackTrace: details.stack,
      context: details.library ?? 'framework',
    );
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.instance.error('uncaught', error, stackTrace: stack);
    return true;
  };

  ErrorWidget.builder = (details) {
    if (kDebugMode) {
      return ErrorWidget(details.exception);
    }
    // Neutral, theme-agnostic placeholder for a widget that failed to build
    // (AUDIT L-3): transparent background, mid-grey icon readable in both
    // light and dark themes.
    return const Center(
      child: Icon(Icons.error_outline, color: Color(0xFF9E9E9E), size: 40),
    );
  };
}
