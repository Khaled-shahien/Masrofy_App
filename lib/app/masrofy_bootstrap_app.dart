import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/branding/brand_assets.dart';
import '../core/diagnostics/app_logger.dart';
import '../core/diagnostics/file_log_sink.dart';
import '../core/feedback/app_feedback.dart';
import '../core/launcher/launcher_quick_add.dart';
import '../core/notifications/bill_reminder_coordinator.dart';
import '../core/notifications/bill_reminder_sync.dart';
import '../core/notifications/budget_alert_service.dart';
import '../core/notifications/fln_notification_gateway.dart';
import '../core/settings/app_settings_store.dart';
import '../core/storage/local_storage_bootstrap.dart';
import '../core/storage/storage_key_store.dart';
import '../core/theme/app_theme.dart';
import '../data/receipts/receipt_store.dart';
import '../di/service_locator.dart';
import '../domain/repositories/transaction_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../presentation/quick_add/quick_add_requests.dart';
import '../presentation/screens/startup/startup_failure_screen.dart';
import '../presentation/widgets/transactions/add_transaction_sheet.dart';
import '../routing/app_routes.dart';
import 'masrofy_app.dart';

typedef AppBootstrap = Future<void> Function();

typedef AppBuilder = Widget Function(BuildContext context);

enum AppBootstrapStatus { initial, initializing, success, failure }

class AppBootstrapController {
  Future<void>? _activeAttempt;
  AppBootstrapStatus _status = AppBootstrapStatus.initial;

  AppBootstrapStatus get status => _status;

  Future<void> run(AppBootstrap bootstrap) {
    final activeAttempt = _activeAttempt;
    if (activeAttempt != null && _status == AppBootstrapStatus.initializing) {
      return activeAttempt;
    }
    _status = AppBootstrapStatus.initializing;
    final attempt = bootstrap().then(
      (_) {
        _status = AppBootstrapStatus.success;
      },
      onError: (Object error, StackTrace stackTrace) {
        _status = AppBootstrapStatus.failure;
        Error.throwWithStackTrace(error, stackTrace);
      },
    );
    _activeAttempt = attempt;
    return attempt;
  }

  Future<void> retry(AppBootstrap bootstrap) {
    _activeAttempt = null;
    return run(bootstrap);
  }
}

class MasrofyBootstrapApp extends StatefulWidget {
  const MasrofyBootstrapApp({
    super.key,
    this.bootstrap,
    this.appBuilder,
    this.locale,
    this.controller,
    this.resetLocalData,
  });

  final AppBootstrap? bootstrap;

  /// Deletes unreadable local data; defaults to
  /// [LocalStorageBootstrap.resetLocalData].
  final AppBootstrap? resetLocalData;
  final AppBuilder? appBuilder;
  final Locale? locale;
  final AppBootstrapController? controller;

  @override
  State<MasrofyBootstrapApp> createState() => _MasrofyBootstrapAppState();
}

class _MasrofyBootstrapAppState extends State<MasrofyBootstrapApp> {
  late Future<void> _bootstrapFuture;
  late final AppBootstrapController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? AppBootstrapController();
    _bootstrapFuture = _controller.run(_bootstrap);
  }

  Future<void> _bootstrap() {
    final bootstrap = widget.bootstrap ?? _defaultBootstrap;
    return bootstrap();
  }

  void _retry() {
    setState(() {
      _bootstrapFuture = _controller.retry(_bootstrap);
    });
  }

  void _resetAndRetry() {
    final reset = widget.resetLocalData ?? LocalStorageBootstrap.resetLocalData;
    setState(() {
      _bootstrapFuture = reset().then((_) => _controller.retry(_bootstrap));
    });
  }

  @override
  Widget build(BuildContext context) {
    // The running app is the root widget itself, not a page inside this
    // startup MaterialApp: otherwise dialogs and overlays pushed on the root
    // navigator (showDialog's default) would take this app's locale and
    // text direction (the phone's language) instead of the user's choice.
    return FutureBuilder<void>(
      future: _bootstrapFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError) {
          return widget.appBuilder?.call(context) ?? const MasrofyApp();
        }
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: widget.locale,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          onGenerateTitle: (context) => AppLocalizations.of(context).appName,
          home: snapshot.connectionState != ConnectionState.done
              ? const _StartupLoadingScreen()
              : StartupFailureScreen(
                  onRetry: _retry,
                  onResetLocalData:
                      snapshot.error is StorageEncryptionException &&
                          (snapshot.error! as StorageEncryptionException)
                              .isUnrecoverable
                      ? _resetAndRetry
                      : null,
                  debugDetails: kDebugMode ? snapshot.error.toString() : null,
                ),
        );
      },
    );
  }
}

Future<void> _defaultBootstrap() async {
  // Restore the diagnostics log first so storage failures are recorded.
  final logger = AppLogger(sink: await createFileLogSink());
  await logger.restore();
  AppLogger.instance = logger;

  final LocalStorageBootstrapResult storageResult;
  try {
    storageResult = await LocalStorageBootstrap.initialize();
  } on Object catch (error, stackTrace) {
    logger.error(
      'startup',
      error,
      stackTrace: stackTrace,
      context: 'storage initialization failed',
    );
    rethrow;
  }
  await configureDependencies(
    existingInstallation: storageResult.existingInstallation,
  );
  AppFeedback.instance = serviceLocator<AppFeedback>();
  unawaited(
    serviceLocator<LauncherQuickAddService>().start(
      (request) => serviceLocator<QuickAddRequests>().request(
        switch (request) {
          LauncherQuickAdd.expense => TransactionEntryMode.expense,
          LauncherQuickAdd.income => TransactionEntryMode.income,
        },
      ),
    ),
  );
  unawaited(_startBillReminders());
  unawaited(_cleanUpReceipts());
}

/// Deletes photos of deleted transactions or replaced receipts. Runs once
/// per start, long after any delete-undo window; best effort.
Future<void> _cleanUpReceipts() async {
  try {
    final store = serviceLocator<ReceiptStore>();
    if (!store.isSupported) {
      return;
    }
    // Leftovers from a pick interrupted by the app closing.
    await deletePickerTemporaryFiles();
    final transactions = await serviceLocator<TransactionRepository>()
        .getTransactions();
    final removed = await removeOrphanReceipts(store, {
      for (final transaction in transactions) ?transaction.receiptId,
    });
    if (removed > 0) {
      AppLogger.instance.info('receipts', 'removed $removed unused photos');
    }
  } on Object catch (error, stackTrace) {
    AppLogger.instance.error('receipts', error, stackTrace: stackTrace);
  }
}

/// Notifications are best effort: a failure here must never block startup.
Future<void> _startBillReminders() async {
  try {
    final l10n = lookupAppLocalizations(
      Locale(serviceLocator<AppSettingsStore>().localeCode),
    );
    void openPayload(String? payload) {
      if (payload == BillReminderSync.billsPayload) {
        serviceLocator<GoRouter>().go('${AppRoutes.plan}?tab=1');
      } else if (payload == BillReminderSync.circlesPayload) {
        serviceLocator<GoRouter>().go('${AppRoutes.plan}?tab=3');
      } else if (payload == BudgetAlertService.payload) {
        serviceLocator<GoRouter>().go('${AppRoutes.plan}?tab=0');
      } else if (payload == BillReminderSync.dailyPayload) {
        serviceLocator<QuickAddRequests>().request();
      }
    }

    final launchPayload = await serviceLocator<FlnNotificationGateway>()
        .initialize(
          channelName: l10n.notificationChannelBills,
          budgetChannelName: l10n.notificationChannelBudgets,
          dailyChannelName: l10n.notificationChannelDaily,
          onTap: openPayload,
        );
    await serviceLocator<BillReminderCoordinator>().start();
    await serviceLocator<BudgetAlertCoordinator>().start();
    if (launchPayload != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => openPayload(launchPayload),
      );
    }
  } on Object catch (error, stackTrace) {
    AppLogger.instance.error(
      'reminders',
      error,
      stackTrace: stackTrace,
      context: 'startup failed',
    );
  }
}

class _StartupLoadingScreen extends StatelessWidget {
  const _StartupLoadingScreen();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  BrandAssets.primaryLogo,
                  height: 136,
                  fit: BoxFit.contain,
                  semanticLabel: l10n.appName,
                ),
                const SizedBox(height: 24),
                const CircularProgressIndicator(),
                const SizedBox(height: 24),
                Text(
                  l10n.startupLoadingTitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.startupLoadingBody,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
