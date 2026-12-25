import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/settings/backup_history_store.dart';
import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../data/demo/demo_data.dart';
import '../../../di/service_locator.dart';
import '../../../domain/entities/financial_transaction.dart';
import '../../../domain/usecases/backup/unsaved_entries.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../data_management/export_actions.dart';
import '../../widgets/layout/icon_badge.dart';

/// Suggests saving a backup when many entries exist only on this phone.
/// The app has no server: a lost phone without a backup loses everything.
class DashboardBackupCard extends StatelessWidget {
  const DashboardBackupCard({
    required this.transactions,
    required this.today,
    super.key,
  });

  final List<FinancialTransaction> transactions;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    if (!serviceLocator.isRegistered<BackupHistoryStore>()) {
      return const SizedBox.shrink();
    }
    final store = serviceLocator<BackupHistoryStore>();
    return ValueListenableBuilder(
      valueListenable: store.history,
      builder: (context, history, _) {
        final now = DateTime.now();
        final unsaved = unsavedEntriesToBackUp(
          transactions.where((transaction) => !isDemoId(transaction.id)),
          lastBackupAt: history.lastBackupAt,
          snoozedUntil: history.snoozedUntil,
          now: now,
        );
        if (unsaved == null) {
          return const SizedBox.shrink();
        }
        final l10n = AppLocalizations.of(context);
        final textTheme = Theme.of(context).textTheme;
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Card(
            key: const ValueKey('dashboard-backup-card'),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.sm,
                    children: [
                      IconBadge(
                        icon: Icons.backup_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.digits(l10n.backupReminderTitle(unsaved)),
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              l10n.backupReminderBody,
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OverflowBar(
                    alignment: MainAxisAlignment.end,
                    spacing: AppSpacing.xs,
                    children: [
                      TextButton(
                        key: const ValueKey('backup-reminder-later'),
                        onPressed: () => unawaited(
                          store.snoozeUntil(now.add(backupSnooze)),
                        ),
                        child: Text(l10n.backupReminderLater),
                      ),
                      FilledButton.tonal(
                        key: const ValueKey('backup-reminder-save'),
                        onPressed: () => unawaited(exportBackup(context)),
                        child: Text(l10n.backupReminderSave),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
