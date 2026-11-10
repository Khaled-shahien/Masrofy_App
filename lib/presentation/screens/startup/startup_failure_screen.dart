import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/branding/brand_assets.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../widgets/empty_state.dart';

class StartupFailureScreen extends StatelessWidget {
  const StartupFailureScreen({
    required this.onRetry,
    this.onResetLocalData,
    this.debugDetails,
    super.key,
  });

  final VoidCallback onRetry;

  /// Offered only when local data is permanently unreadable on this device
  /// (for example after a device restore without the encryption key).
  final VoidCallback? onResetLocalData;
  final String? debugDetails;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onReset = onResetLocalData;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  BrandAssets.primaryLogo,
                  height: 120,
                  fit: BoxFit.contain,
                  semanticLabel: l10n.appName,
                ),
                const SizedBox(height: AppSpacing.lg),
                EmptyState(
                  icon: onReset == null
                      ? Icons.error_outline
                      : Icons.lock_reset_outlined,
                  title: l10n.startupFailureTitle,
                  body: onReset == null
                      ? l10n.startupFailureBody
                      : l10n.startupUnreadableDataBody,
                  action: onReset == null
                      ? FilledButton(
                          onPressed: onRetry,
                          child: Text(l10n.commonRetry),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            FilledButton(
                              key: const ValueKey('startup-reset-local-data'),
                              onPressed: () => _confirmReset(context, onReset),
                              child: Text(l10n.startupResetLocalDataAction),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            TextButton(
                              onPressed: onRetry,
                              child: Text(l10n.commonRetry),
                            ),
                          ],
                        ),
                ),
                if (kDebugMode && debugDetails != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    debugDetails!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, VoidCallback onReset) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.startupResetLocalDataTitle),
        content: Text(l10n.startupResetLocalDataBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey('startup-reset-local-data-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.startupResetLocalDataAction),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      onReset();
    }
  }
}
