import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/diagnostics/app_logger.dart';
import '../../core/feedback/app_feedback.dart';
import '../../domain/entities/exported_file.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/blocking_progress.dart';
import '../widgets/feedback/app_snack.dart';
import 'backup_passphrase_dialogs.dart';
import 'data_management_controller.dart';

/// Builds a file behind a progress dialog, hands it to [deliver] (by default
/// the system's save dialog) and says how it went. A `null` location means
/// the user cancelled, which is not an error.
Future<void> exportFile(
  BuildContext context, {
  required Future<ExportedFile> Function() build,
  Future<String?> Function(ExportedFile file)? deliver,
}) async {
  final l10n = AppLocalizations.of(context);
  final controller = context.read<DataManagementController>();
  try {
    final file = await runWithBlockingProgress(
      context,
      label: l10n.commonPleaseWait,
      task: build,
    );
    final location = await (deliver ?? controller.save)(file);
    if (location == null || !context.mounted) {
      return;
    }
    showAppSnack(
      context,
      l10n.exportSavedMessage(file.fileName),
      cue: FeedbackCue.success,
    );
  } on Object catch (error, stackTrace) {
    AppLogger.instance.error('export', error, stackTrace: stackTrace);
    if (context.mounted) {
      showAppSnack(
        context,
        l10n.exportFailedMessage,
        cue: FeedbackCue.error,
      );
    }
  }
}

/// Saves a backup. Password protection is offered first and recommended
/// (D-032); a plain file still shows the explicit "not encrypted" warning.
Future<void> exportBackup(BuildContext context) async {
  final choice = await showBackupProtectDialog(context);
  if (choice == null || !context.mounted) {
    return;
  }
  final controller = context.read<DataManagementController>();
  await exportFile(
    context,
    build: () => controller.buildBackup(
      passphrase: switch (choice) {
        EncryptBackup(:final passphrase) => passphrase,
        PlainBackup() => null,
      },
    ),
    deliver: controller.saveBackup,
  );
}
