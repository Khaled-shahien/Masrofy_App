import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;

import '../../../core/app_info.dart';
import '../../../core/branding/brand_assets.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/feedback/app_feedback.dart';
import '../../../core/feedback/feedback_settings_store.dart';
import '../../../core/notifications/budget_alert_service.dart';
import '../../../core/notifications/notification_gateway.dart';
import '../../../core/notifications/reminder_settings_store.dart';
import '../../../core/security/app_lock_service.dart';
import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../data/backup/backup_file_picker.dart';
import '../../../data/backup/backup_restore_service.dart';
import '../../../di/service_locator.dart';
import '../../../domain/entities/exported_file.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routing/app_router.dart';
import '../../cubits/security/app_lock_cubit.dart';
import '../../cubits/security/app_lock_state.dart';
import '../../cubits/settings/app_settings_cubit.dart';
import '../../data_management/data_management_controller.dart';
import '../../data_management/export_labels_l10n.dart';
import '../../security/pin_input.dart';
import '../../tour/guided_tour_controller.dart';
import '../../widgets/blocking_progress.dart';
import '../../widgets/demo/demo_data_actions.dart';
import '../../widgets/feedback/app_snack.dart';
import '../../widgets/layout/app_segmented_control.dart';
import '../../widgets/layout/icon_badge.dart';
import 'backup_passphrase_dialogs.dart';
import 'bill_reminder_settings_card.dart';
import 'feedback_settings_card.dart';
import 'settings_icon.dart';

part 'settings_dialogs.dart';
part 'settings_tiles.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return BlocBuilder<AppSettingsCubit, AppSettingsState>(
      builder: (context, settings) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final padding = responsivePagePadding(constraints);
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: padding.left),
                  sliver: SliverList.list(
                    children: [
                      _SettingsSection(
                        title: l10n.themeSectionTitle,
                        children: [
                          _SettingsPadding(
                            child: AppSegmentedControl<ThemeMode>(
                              selected: settings.themeMode,
                              onChanged: (mode) => _setThemeMode(context, mode),
                              segments: [
                                AppSegment(
                                  value: ThemeMode.system,
                                  icon: Icons.brightness_auto_outlined,
                                  label: l10n.themeModeSystem,
                                ),
                                AppSegment(
                                  value: ThemeMode.light,
                                  icon: Icons.light_mode_outlined,
                                  label: l10n.themeModeLight,
                                ),
                                AppSegment(
                                  value: ThemeMode.dark,
                                  icon: Icons.dark_mode_outlined,
                                  label: l10n.themeModeDark,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      _SettingsSection(
                        title: l10n.languageSectionTitle,
                        children: [
                          _SettingsPadding(
                            child: AppSegmentedControl<String>(
                              selected: settings.locale.languageCode,
                              onChanged: (code) => _setLocale(context, code),
                              segments: [
                                AppSegment(
                                  value: 'ar',
                                  label: l10n.languageArabic,
                                ),
                                AppSegment(
                                  value: 'en',
                                  label: l10n.languageEnglish,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Card(
                        margin: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _SettingsActionTile(
                          key: const ValueKey('settings-categories-tile'),
                          icon: Icons.category_outlined,
                          title: l10n.settingsCategoriesTitle,
                          subtitle: l10n.settingsCategoriesSubtitle,
                          onTap: () => context.push(AppRoutes.categories),
                        ),
                      ),
                      _SettingsSection(
                        title: l10n.settingsRemindersTitle,
                        children: [
                          BillReminderSettingsCard(
                            store: serviceLocator<ReminderSettingsStore>(),
                            permissions:
                                serviceLocator<NotificationPermissions>(),
                            budgetAlerts:
                                serviceLocator
                                    .isRegistered<BudgetAlertService>()
                                ? serviceLocator<BudgetAlertService>()
                                : null,
                          ),
                        ],
                      ),
                      BlocBuilder<AppLockCubit, AppLockState>(
                        builder: (context, lock) => _SettingsSection(
                          title: l10n.privacySecuritySectionTitle,
                          children: _privacyRows(context, settings, lock),
                        ),
                      ),
                      _SettingsSection(
                        title: l10n.feedbackSectionTitle,
                        children: [
                          FeedbackSettingsCard(
                            store: serviceLocator<FeedbackSettingsStore>(),
                          ),
                        ],
                      ),
                      _SettingsSection(
                        title: l10n.settingsDataManagementTitle,
                        children: _dataRows(context),
                      ),
                      _SettingsSection(
                        title: l10n.settingsHelpTitle,
                        children: [
                          _SettingsActionTile(
                            key: const ValueKey('settings-onboarding-tile'),
                            icon: Icons.flag_outlined,
                            title: l10n.settingsViewOnboardingTitle,
                            subtitle: l10n.settingsViewOnboardingSubtitle,
                            onTap: () =>
                                context.push(AppRoutes.onboardingPreview),
                          ),
                          if (serviceLocator
                              .isRegistered<GuidedTourController>()) ...[
                            const _SettingsDivider(),
                            _SettingsActionTile(
                              key: const ValueKey('settings-replay-tour-tile'),
                              icon: Icons.tour_outlined,
                              title: l10n.tourReplayTitle,
                              subtitle: l10n.tourReplaySubtitle,
                              onTap: () {
                                context.go(AppRoutes.dashboard);
                                unawaited(
                                  serviceLocator<GuidedTourController>()
                                      .replay(),
                                );
                              },
                            ),
                          ],
                          const _SettingsDivider(),
                          _SettingsActionTile(
                            key: const ValueKey('settings-licenses-tile'),
                            icon: Icons.description_outlined,
                            title: l10n.settingsLicensesTitle,
                            subtitle: l10n.settingsLicensesSubtitle,
                            onTap: () => showLicensePage(
                              context: context,
                              applicationName: l10n.appName,
                              applicationVersion: AppInfo.version,
                            ),
                          ),
                        ],
                      ),
                      const _AboutApp(),
                      SizedBox(height: padding.bottom),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  List<Widget> _privacyRows(
    BuildContext context,
    AppSettingsState settings,
    AppLockState lock,
  ) {
    final l10n = AppLocalizations.of(context);
    return [
      SwitchListTile(
        secondary: const SettingsIcon(Icons.visibility_off_outlined),
        title: Text(l10n.hideFinancialAmountsTitle),
        subtitle: Text(l10n.hideFinancialAmountsSubtitle),
        value: settings.hideFinancialAmounts,
        onChanged: (value) => unawaited(
          context.read<AppSettingsCubit>().setHideFinancialAmounts(value),
        ),
      ),
      const _SettingsDivider(),
      if (!lock.isEnabled)
        _SettingsActionTile(
          key: const ValueKey('settings-enable-app-lock-tile'),
          icon: Icons.lock_outline,
          title: l10n.appLockEnableTitle,
          subtitle: l10n.appLockEnableSubtitle,
          onTap: () => _enableAppLock(context),
        )
      else ...[
        _SettingsActionTile(
          key: const ValueKey('settings-change-pin-tile'),
          icon: Icons.pin_outlined,
          title: l10n.appLockChangePinTitle,
          subtitle: l10n.appLockChangePinSubtitle,
          onTap: () => _changeAppLockPin(context),
        ),
        const _SettingsDivider(),
        if (lock.biometricAvailability.isAvailable) ...[
          SwitchListTile(
            key: const ValueKey('settings-biometric-switch'),
            secondary: const SettingsIcon(Icons.fingerprint),
            title: Text(l10n.appLockBiometricEnableTitle),
            subtitle: Text(l10n.appLockBiometricEnableSubtitle),
            value: lock.lockStatus.biometricEnabled,
            onChanged: (value) =>
                unawaited(_setBiometricUnlock(context, value)),
          ),
          const _SettingsDivider(),
        ],
        _SettingsActionTile(
          key: const ValueKey('settings-disable-app-lock-tile'),
          icon: Icons.lock_open_outlined,
          title: l10n.appLockDisableTitle,
          subtitle: l10n.appLockDisableSubtitle,
          onTap: () => _disableAppLock(context),
        ),
      ],
      _SettingsPadding(
        child: Text(
          l10n.localPrivacyExplanation,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ];
  }

  List<Widget> _dataRows(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      _SettingsActionTile(
        key: const ValueKey('settings-export-backup-tile'),
        icon: Icons.backup_outlined,
        title: l10n.settingsExportBackupTitle,
        subtitle: l10n.settingsExportBackupSubtitle,
        onTap: () => _exportBackup(context),
      ),
      const _SettingsDivider(),
      _SettingsActionTile(
        key: const ValueKey('settings-import-backup-tile'),
        icon: Icons.restore_page_outlined,
        title: l10n.settingsImportBackupTitle,
        subtitle: l10n.settingsImportBackupSubtitle,
        onTap: () => _importBackup(context),
      ),
      const _SettingsDivider(),
      _SettingsActionTile(
        key: const ValueKey('settings-import-csv-tile'),
        icon: Icons.upload_file_outlined,
        title: l10n.settingsImportCsvTitle,
        subtitle: l10n.settingsImportCsvSubtitle,
        onTap: () => context.push(AppRoutes.csvImport),
      ),
      const _SettingsDivider(),
      _SettingsActionTile(
        key: const ValueKey('settings-export-transactions-tile'),
        icon: Icons.table_chart_outlined,
        title: l10n.settingsExportAllTransactionsTitle,
        subtitle: l10n.settingsExportAllTransactionsSubtitle,
        onTap: () => _exportAllTransactions(context),
      ),
      const _SettingsDivider(),
      _SettingsActionTile(
        key: const ValueKey('settings-export-report-tile'),
        icon: Icons.picture_as_pdf_outlined,
        title: l10n.settingsExportCurrentReportTitle,
        subtitle: l10n.settingsExportCurrentReportSubtitle,
        onTap: () => _exportCurrentMonthReport(context),
      ),
      const _SettingsDivider(),
      _SettingsActionTile(
        key: const ValueKey('settings-export-diagnostics-tile'),
        icon: Icons.bug_report_outlined,
        title: l10n.settingsExportDiagnosticsTitle,
        subtitle: l10n.settingsExportDiagnosticsSubtitle,
        onTap: () => _exportDiagnostics(context),
      ),
      if (watchDemoDataPresent(context)) ...[
        const _SettingsDivider(),
        _SettingsActionTile(
          key: const ValueKey('settings-remove-demo-tile'),
          icon: Icons.science_outlined,
          title: l10n.demoDataRemoveTitle,
          subtitle: l10n.demoDataRemoveSubtitle,
          onTap: () => confirmRemoveDemoData(context),
        ),
      ],
      const _SettingsDivider(),
      _SettingsActionTile(
        key: const ValueKey('settings-delete-data-tile'),
        icon: Icons.delete_forever_outlined,
        title: l10n.settingsDeleteAllDataTitle,
        subtitle: l10n.settingsDeleteAllDataSubtitle,
        destructive: true,
        onTap: () => _deleteAllLocalData(context),
      ),
      _SettingsPadding(
        child: Text(
          l10n.settingsStoragePrivacyNote,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ];
  }

  void _setLocale(BuildContext context, String value) {
    unawaited(context.read<AppSettingsCubit>().setLocale(Locale(value)));
  }

  void _setThemeMode(BuildContext context, ThemeMode value) {
    unawaited(context.read<AppSettingsCubit>().setThemeMode(value));
  }

  Future<void> _exportBackup(BuildContext context) async {
    // Password protection is offered first and recommended (D-032); a
    // plain export still shows the explicit "not encrypted" warning.
    final choice = await showBackupProtectDialog(context);
    if (choice == null || !context.mounted) {
      return;
    }
    final controller = context.read<DataManagementController>();
    await _saveExport(
      context,
      build: () => controller.buildBackup(
        passphrase: switch (choice) {
          EncryptBackup(:final passphrase) => passphrase,
          PlainBackup() => null,
        },
      ),
    );
  }

  /// Builds an export behind a progress dialog, then lets the user choose
  /// where to save it. Cancelling the save dialog is not an error.
  Future<void> _saveExport(
    BuildContext context, {
    required Future<ExportedFile> Function() build,
  }) async {
    final l10n = AppLocalizations.of(context);
    final controller = context.read<DataManagementController>();
    try {
      final file = await runWithBlockingProgress(
        context,
        label: l10n.commonPleaseWait,
        task: build,
      );
      final location = await controller.save(file);
      if (location == null || !context.mounted) {
        return;
      }
      showAppSnack(
        context,
        l10n.exportSavedMessage(file.fileName),
        cue: FeedbackCue.success,
      );
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('settings', error, stackTrace: stackTrace);
      if (context.mounted) {
        showAppSnack(
          context,
          l10n.exportFailedMessage,
          cue: FeedbackCue.error,
        );
      }
    }
  }

  Future<void> _importBackup(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final controller = context.read<DataManagementController>();
    PickedBackupFile? pickedFile;
    try {
      pickedFile = await controller.pickBackup();
    } on BackupFilePickerException {
      if (context.mounted) {
        showAppSnack(
          context,
          l10n.backupImportInvalidFile,
          cue: FeedbackCue.error,
        );
      }
      return;
    }
    if (pickedFile == null || !context.mounted) {
      return;
    }
    final mode = await showDialog<BackupImportMode>(
      context: context,
      builder: (_) => _BackupImportModeDialog(
        localizations: l10n,
        fileName: pickedFile!.name,
      ),
    );
    if (mode == null || !context.mounted) {
      return;
    }
    if (mode == BackupImportMode.replace) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => _DangerConfirmDialog(
          title: l10n.backupImportDialogTitle,
          body: l10n.backupImportReplaceWarning,
          hintText: l10n.deleteAllDataConfirmHint,
          actionLabel: l10n.commonConfirm,
          localizations: l10n,
        ),
      );
      if (confirmed != true || !context.mounted) {
        return;
      }
    }

    final bytes = pickedFile.bytes;
    final encrypted = controller.isEncryptedBackup(bytes);
    var wrongPassphrase = false;
    while (true) {
      String? passphrase;
      if (encrypted) {
        passphrase = await showBackupPassphrasePrompt(
          context,
          previousAttemptFailed: wrongPassphrase,
        );
        if (passphrase == null || !context.mounted) {
          return;
        }
      }
      try {
        await runWithBlockingProgress(
          context,
          label: l10n.commonPleaseWait,
          task: () =>
              controller.restore(bytes, mode: mode, passphrase: passphrase),
        );
        if (!context.mounted) {
          return;
        }
        context.read<AppSettingsCubit>().reload();
        showAppSnack(
          context,
          l10n.backupImportSuccess,
          cue: FeedbackCue.success,
        );
        return;
      } on BackupRestoreException catch (error) {
        if (error.reason == BackupRestoreFailureReason.wrongPassphrase &&
            context.mounted) {
          wrongPassphrase = true;
          continue; // ask again; nothing was written
        }
        AppLogger.instance.error('settings', error);
        if (context.mounted) {
          showAppSnack(
            context,
            l10n.backupImportFailed,
            cue: FeedbackCue.error,
          );
        }
        return;
      } on Object catch (error, stackTrace) {
        AppLogger.instance.error('settings', error, stackTrace: stackTrace);
        if (context.mounted) {
          showAppSnack(
            context,
            l10n.backupImportFailed,
            cue: FeedbackCue.error,
          );
        }
        return;
      }
    }
  }

  Future<void> _exportAllTransactions(BuildContext context) async {
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final controller = context.read<DataManagementController>();
    await _saveExport(
      context,
      build: () => controller.buildTransactionsExcel(
        localeName: localeName,
        labels: exportLabelsOf(context),
      ),
    );
  }

  Future<void> _exportCurrentMonthReport(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final controller = context.read<DataManagementController>();
    final dateFormat = intl.DateFormat.yMMMd(localeName);
    try {
      final file = await runWithBlockingProgress(
        context,
        label: l10n.commonPleaseWait,
        task: () => controller.buildMonthReportPdf(
          labels: exportLabelsOf(context),
          title: l10n.reportsTitle,
          rangeLabel: (start, end) => l10n.reportsDateRange(
            dateFormat.format(start),
            dateFormat.format(end),
          ),
          localeName: localeName,
        ),
      );
      await controller.sharePdf(file);
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('settings', error, stackTrace: stackTrace);
      if (context.mounted) {
        showAppSnack(
          context,
          l10n.exportFailedMessage,
          cue: FeedbackCue.error,
        );
      }
    }
  }

  Future<void> _exportDiagnostics(BuildContext context) async {
    final controller = context.read<DataManagementController>();
    await _saveExport(
      context,
      build: () async => controller.buildDiagnostics(),
    );
  }

  Future<void> _deleteAllLocalData(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final controller = context.read<DataManagementController>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _DangerConfirmDialog(
        title: l10n.deleteAllDataDialogTitle,
        body: l10n.deleteAllDataDialogBody,
        hintText: l10n.deleteAllDataConfirmHint,
        actionLabel: l10n.commonDelete,
        localizations: l10n,
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }

    try {
      await runWithBlockingProgress(
        context,
        label: l10n.commonPleaseWait,
        task: controller.deleteAllLocalData,
      );
      if (!context.mounted) {
        return;
      }
      context.read<AppSettingsCubit>().reload();
      showAppSnack(
        context,
        l10n.deleteAllDataSuccess,
        cue: FeedbackCue.removal,
      );
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('settings', error, stackTrace: stackTrace);
      if (context.mounted) {
        showAppSnack(
          context,
          l10n.deleteAllDataFailed,
          cue: FeedbackCue.error,
        );
      }
    }
  }

  Future<void> _enableAppLock(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final pin = await showDialog<String>(
      context: context,
      builder: (_) => _PinSetupDialog(localizations: l10n),
    );
    if (pin == null || !context.mounted) {
      return;
    }
    try {
      await context.read<AppLockCubit>().setupPin(pin);
      if (context.mounted) {
        showAppSnack(
          context,
          l10n.appLockEnabledMessage,
          cue: FeedbackCue.success,
        );
      }
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('settings', error, stackTrace: stackTrace);
      if (context.mounted) {
        showAppSnack(
          context,
          l10n.appLockOperationFailed,
          cue: FeedbackCue.error,
        );
      }
    }
  }

  Future<void> _changeAppLockPin(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final request = await showDialog<_PinChangeRequest>(
      context: context,
      builder: (_) => _PinSetupDialog(
        localizations: l10n,
        requireCurrentPin: true,
      ),
    );
    if (request == null || !context.mounted) {
      return;
    }
    try {
      await context.read<AppLockCubit>().changePin(
        currentPin: request.currentPin,
        newPin: request.newPin,
      );
      if (context.mounted) {
        showAppSnack(
          context,
          l10n.appLockPinChangedMessage,
          cue: FeedbackCue.success,
        );
      }
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('settings', error, stackTrace: stackTrace);
      if (context.mounted) {
        showAppSnack(
          context,
          l10n.appLockOperationFailed,
          cue: FeedbackCue.error,
        );
      }
    }
  }

  Future<void> _disableAppLock(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final pin = await showDialog<String>(
      context: context,
      builder: (_) => _CurrentPinDialog(localizations: l10n),
    );
    if (pin == null || !context.mounted) {
      return;
    }
    try {
      await context.read<AppLockCubit>().disable(currentPin: pin);
      if (context.mounted) {
        showAppSnack(
          context,
          l10n.appLockDisabledMessage,
          cue: FeedbackCue.success,
        );
      }
    } on Object catch (error, stackTrace) {
      AppLogger.instance.error('settings', error, stackTrace: stackTrace);
      if (context.mounted) {
        showAppSnack(
          context,
          l10n.appLockOperationFailed,
          cue: FeedbackCue.error,
        );
      }
    }
  }

  Future<void> _setBiometricUnlock(
    BuildContext context,
    bool enabled,
  ) async {
    final l10n = AppLocalizations.of(context);
    final pin = await showDialog<String>(
      context: context,
      builder: (_) => _CurrentPinDialog(
        title: enabled
            ? l10n.appLockBiometricEnableTitle
            : l10n.appLockBiometricDisableTitle,
        localizations: l10n,
      ),
    );
    if (pin == null || !context.mounted) {
      return;
    }
    final success = await context.read<AppLockCubit>().setBiometricEnabled(
      enabled: enabled,
      currentPin: pin,
    );
    if (!context.mounted) {
      return;
    }
    showAppSnack(
      context,
      success
          ? enabled
                ? l10n.appLockBiometricEnabledMessage
                : l10n.appLockBiometricDisabledMessage
          : l10n.appLockOperationFailed,
      cue: success ? FeedbackCue.success : FeedbackCue.error,
    );
  }
}

class _AboutApp extends StatelessWidget {
  const _AboutApp();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: AppRadii.card,
            child: Image.asset(
              BrandAssets.primaryLogo,
              width: 72,
              height: 72,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.appName, style: textTheme.titleMedium),
          Text(
            l10n.digits(l10n.settingsVersion(AppInfo.version)),
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.settingsAboutDescription,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
