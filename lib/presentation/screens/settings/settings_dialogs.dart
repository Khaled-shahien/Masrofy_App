part of 'settings_screen.dart';

class _PinChangeRequest {
  const _PinChangeRequest({
    required this.currentPin,
    required this.newPin,
  });

  final String currentPin;
  final String newPin;
}

class _PinSetupDialog extends StatefulWidget {
  const _PinSetupDialog({
    required this.localizations,
    this.requireCurrentPin = false,
  });

  final AppLocalizations localizations;
  final bool requireCurrentPin;

  @override
  State<_PinSetupDialog> createState() => _PinSetupDialogState();
}

class _PinSetupDialogState extends State<_PinSetupDialog> {
  final TextEditingController _currentController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  bool get _isValid {
    final pin = _pinController.text.trim();
    final current = _currentController.text.trim();
    return isValidPinInput(pin) &&
        AppLockService.normalizePin(pin) ==
            AppLockService.normalizePin(_confirmController.text) &&
        (!widget.requireCurrentPin || isValidPinInput(current));
  }

  @override
  void dispose() {
    _currentController.dispose();
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.localizations;
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.requireCurrentPin
            ? l10n.appLockChangePinTitle
            : l10n.appLockEnableTitle,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.requireCurrentPin) ...[
            TextField(
              controller: _currentController,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: pinInputFormatters,
              decoration: InputDecoration(
                labelText: l10n.appLockCurrentPinLabel,
                prefixIcon: const Icon(Icons.lock_outline),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          TextField(
            controller: _pinController,
            obscureText: true,
            keyboardType: TextInputType.number,
            inputFormatters: pinInputFormatters,
            decoration: InputDecoration(
              labelText: l10n.appLockPinLabel,
              helperText: l10n.appLockPinHelper,
              helperMaxLines: 3,
              prefixIcon: const Icon(Icons.pin_outlined),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _confirmController,
            obscureText: true,
            keyboardType: TextInputType.number,
            inputFormatters: pinInputFormatters,
            decoration: InputDecoration(
              labelText: l10n.appLockConfirmPinLabel,
              prefixIcon: const Icon(Icons.verified_user_outlined),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _isValid
              ? () {
                  final pin = _pinController.text.trim();
                  if (widget.requireCurrentPin) {
                    Navigator.of(context).pop(
                      _PinChangeRequest(
                        currentPin: _currentController.text.trim(),
                        newPin: pin,
                      ),
                    );
                  } else {
                    Navigator.of(context).pop(pin);
                  }
                }
              : null,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}

class _CurrentPinDialog extends StatefulWidget {
  const _CurrentPinDialog({
    required this.localizations,
    this.title,
  });

  final AppLocalizations localizations;
  final String? title;

  @override
  State<_CurrentPinDialog> createState() => _CurrentPinDialogState();
}

class _CurrentPinDialogState extends State<_CurrentPinDialog> {
  final TextEditingController _controller = TextEditingController();

  bool get _isValid => isValidPinInput(_controller.text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.localizations;
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title ?? l10n.appLockDisableTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        obscureText: true,
        keyboardType: TextInputType.number,
        inputFormatters: pinInputFormatters,
        decoration: InputDecoration(
          labelText: l10n.appLockCurrentPinLabel,
          prefixIcon: const Icon(Icons.lock_outline),
        ),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _isValid
              ? () => Navigator.of(context).pop(_controller.text.trim())
              : null,
          child: Text(l10n.commonConfirm),
        ),
      ],
    );
  }
}

class _BackupImportModeDialog extends StatefulWidget {
  const _BackupImportModeDialog({
    required this.localizations,
    required this.fileName,
  });

  final AppLocalizations localizations;
  final String fileName;

  @override
  State<_BackupImportModeDialog> createState() =>
      _BackupImportModeDialogState();
}

class _BackupImportModeDialogState extends State<_BackupImportModeDialog> {
  BackupImportMode _mode = BackupImportMode.merge;

  @override
  Widget build(BuildContext context) {
    final l10n = widget.localizations;

    return AlertDialog(
      scrollable: true,
      title: Text(l10n.backupImportDialogTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.backupSelectedFile(widget.fileName)),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<BackupImportMode>(
            isExpanded: true,
            initialValue: _mode,
            decoration: InputDecoration(
              labelText: l10n.backupImportModeLabel,
              prefixIcon: const Icon(Icons.merge_type_outlined),
            ),
            items: [
              DropdownMenuItem(
                value: BackupImportMode.merge,
                child: Text(l10n.backupImportMerge),
              ),
              DropdownMenuItem(
                value: BackupImportMode.replace,
                child: Text(l10n.backupImportReplace),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _mode = value);
              }
            },
          ),
          if (_mode == BackupImportMode.replace) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.backupImportReplaceWarning,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(_mode),
          icon: const Icon(Icons.restore_outlined),
          label: Text(l10n.backupImportAction),
        ),
      ],
    );
  }
}

class _DangerConfirmDialog extends StatefulWidget {
  const _DangerConfirmDialog({
    required this.title,
    required this.body,
    required this.hintText,
    required this.actionLabel,
    required this.localizations,
  });

  final String title;
  final String body;
  final String hintText;
  final String actionLabel;
  final AppLocalizations localizations;

  @override
  State<_DangerConfirmDialog> createState() => _DangerConfirmDialogState();
}

class _DangerConfirmDialogState extends State<_DangerConfirmDialog> {
  final TextEditingController _controller = TextEditingController();

  /// The word in the app language, or the English one, in any letter case.
  bool get _isConfirmed {
    final typed = _controller.text.trim().toLowerCase();
    return typed == widget.localizations.deleteConfirmWord.toLowerCase() ||
        typed == 'delete';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.body),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: widget.hintText,
              prefixIcon: const Icon(Icons.warning_amber_outlined),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(widget.localizations.commonCancel),
        ),
        FilledButton(
          onPressed: _isConfirmed
              ? () => Navigator.of(context).pop(true)
              : null,
          child: Text(widget.actionLabel),
        ),
      ],
    );
  }
}
