import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/feedback/app_feedback.dart';
import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../data/demo/demo_data.dart';
import '../../../di/service_locator.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/accounts/accounts_cubit.dart';
import '../../cubits/transactions/transactions_cubit.dart';
import '../blocking_progress.dart';
import '../feedback/app_snack.dart';

/// Whether sample transactions or accounts are present. False in trees
/// without those cubits (isolated screen tests).
bool watchDemoDataPresent(BuildContext context) {
  bool watch<C extends StateStreamable<Object?>>(bool Function(C) test) {
    try {
      return context.select<C, bool>(test);
    } on ProviderNotFoundException {
      return false;
    }
  }

  // Both are always watched (no short-circuit), so the dependencies are
  // the same on every build.
  final inTransactions = watch<TransactionsCubit>(
    (cubit) => cubit.state.transactions.any((t) => isDemoId(t.id)),
  );
  final inAccounts = watch<AccountsCubit>(
    (cubit) => cubit.state.overview.active.any(
      (balance) => isDemoId(balance.account.id),
    ),
  );
  return inTransactions || inAccounts;
}

DemoDataService? _service() => serviceLocator.isRegistered<DemoDataService>()
    ? serviceLocator<DemoDataService>()
    : null;

Future<void> loadDemoData(BuildContext context) async {
  final service = _service();
  if (service == null) {
    return;
  }
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    if (!await service.canLoad()) {
      showAppSnackOn(messenger, l10n, l10n.demoDataNotEmpty);
      return;
    }
    if (!context.mounted) {
      return;
    }
    await runWithBlockingProgress(
      context,
      label: l10n.commonPleaseWait,
      task: service.load,
    );
    showAppSnackOn(
      messenger,
      l10n,
      l10n.demoDataLoaded,
      cue: FeedbackCue.success,
    );
  } on Object catch (error, stackTrace) {
    AppLogger.instance.error('demo', error, stackTrace: stackTrace);
    showAppSnackOn(
      messenger,
      l10n,
      l10n.demoDataFailed,
      cue: FeedbackCue.error,
    );
  }
}

Future<void> confirmRemoveDemoData(BuildContext context) async {
  final service = _service();
  if (service == null) {
    return;
  }
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.demoDataRemoveTitle),
      content: Text(l10n.demoDataRemoveBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const ValueKey('demo-remove-confirm'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.demoDataRemoveAction),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) {
    return;
  }
  try {
    final kept = await runWithBlockingProgress(
      context,
      label: l10n.commonPleaseWait,
      task: service.remove,
    );
    showAppSnackOn(
      messenger,
      l10n,
      kept > 0
          ? l10n.digits(l10n.demoDataRemovedKept(kept))
          : l10n.demoDataRemoved,
      cue: FeedbackCue.removal,
    );
  } on Object catch (error, stackTrace) {
    AppLogger.instance.error('demo', error, stackTrace: stackTrace);
    showAppSnackOn(
      messenger,
      l10n,
      l10n.demoDataFailed,
      cue: FeedbackCue.error,
    );
  }
}

/// Shown on Home while sample data is present, so it is never mistaken
/// for the user's own money.
class DemoDataBanner extends StatelessWidget {
  const DemoDataBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (!watchDemoDataPresent(context)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Card(
        key: const ValueKey('demo-data-banner'),
        color: scheme.tertiaryContainer,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppSpacing.md,
            end: AppSpacing.xxs,
            top: AppSpacing.xxs,
            bottom: AppSpacing.xxs,
          ),
          child: Row(
            children: [
              Icon(
                Icons.science_outlined,
                size: AppIconSizes.ml,
                color: scheme.onTertiaryContainer,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.demoDataBanner,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onTertiaryContainer,
                  ),
                ),
              ),
              TextButton(
                key: const ValueKey('demo-remove-button'),
                style: TextButton.styleFrom(
                  foregroundColor: scheme.onTertiaryContainer,
                ),
                onPressed: () => confirmRemoveDemoData(context),
                child: Text(l10n.demoDataRemoveAction),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
