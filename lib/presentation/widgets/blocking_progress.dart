import 'dart:async';

import 'package:flutter/material.dart';

/// Runs [task] behind a non-dismissible progress dialog.
///
/// Used for multi-second local work (building exports, restoring backups,
/// deleting data). The modal barrier also prevents the action from being
/// triggered twice (AUDIT M-17). The dialog is always closed, even if [task]
/// throws.
Future<T> runWithBlockingProgress<T>(
  BuildContext context, {
  required String label,
  required Future<T> Function() task,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  var dialogShown = true;
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (_) => _BlockingProgressDialog(label: label),
    ).whenComplete(() => dialogShown = false),
  );
  try {
    return await task();
  } finally {
    if (dialogShown && navigator.mounted) {
      navigator.pop();
    }
  }
}

class _BlockingProgressDialog extends StatelessWidget {
  const _BlockingProgressDialog({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        key: const ValueKey('blocking-progress-dialog'),
        content: Row(
          children: [
            const SizedBox.square(
              dimension: 28,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(width: 20),
            Expanded(child: Text(label)),
          ],
        ),
      ),
    );
  }
}
