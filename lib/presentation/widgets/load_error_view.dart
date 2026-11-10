import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'empty_state.dart';

/// Full-screen error state with a retry action, used when a screen's data
/// could not be loaded at all.
class LoadErrorView extends StatelessWidget {
  const LoadErrorView({required this.title, required this.onRetry, super.key});

  final String title;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: Icons.error_outline,
      title: title,
      body: l10n.commonLoadErrorBody,
      action: FilledButton.icon(
        key: const ValueKey('load-error-retry'),
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: Text(l10n.commonRetry),
      ),
    );
  }
}
