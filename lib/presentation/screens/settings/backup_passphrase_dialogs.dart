import 'package:flutter/material.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../data/backup/backup_encryption.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The user's choice when exporting a backup.
sealed class BackupProtectChoice {
  const BackupProtectChoice();
}

final class EncryptBackup extends BackupProtectChoice {
  const EncryptBackup(this.passphrase);

  final String passphrase;
}

final class PlainBackup extends BackupProtectChoice {
  const PlainBackup();
}

/// Asks for a backup password (recommended) or confirms a plain export.
/// Returns `null` when cancelled.
Future<BackupProtectChoice?> showBackupProtectDialog(BuildContext context) {
  return showDialog<BackupProtectChoice>(
    context: context,
    builder: (_) => const _BackupProtectDialog(),
  );
}

/// Asks for the password of an encrypted backup; `null` when cancelled.
Future<String?> showBackupPassphrasePrompt(
  BuildContext context, {
  bool previousAttemptFailed = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) =>
        _PassphrasePromptDialog(previousAttemptFailed: previousAttemptFailed),
  );
}

class _BackupProtectDialog extends StatefulWidget {
  const _BackupProtectDialog();

  @override
  State<_BackupProtectDialog> createState() => _BackupProtectDialogState();
}

class _BackupProtectDialogState extends State<_BackupProtectDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passphrase = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _passphrase.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      icon: const Icon(Icons.lock_outline),
      title: Text(l10n.backupProtectTitle),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.backupProtectBody),
              const SizedBox(height: AppSpacing.md),
              _PassphraseField(
                fieldKey: const ValueKey('backup-passphrase-field'),
                controller: _passphrase,
                label: l10n.backupPassphraseLabel,
                obscure: _obscure,
                onToggle: () => setState(() => _obscure = !_obscure),
                validator: (value) =>
                    (value ?? '').length < BackupEncryption.minPassphraseLength
                    ? l10n.backupPassphraseTooShort
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              _PassphraseField(
                fieldKey: const ValueKey('backup-passphrase-confirm-field'),
                controller: _confirm,
                label: l10n.backupPassphraseConfirmLabel,
                obscure: _obscure,
                onToggle: () => setState(() => _obscure = !_obscure),
                validator: (value) => value != _passphrase.text
                    ? l10n.backupPassphraseMismatch
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.backupPassphraseForgetWarning,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.receiptBackupNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          key: const ValueKey('backup-save-plain-button'),
          onPressed: _confirmPlain,
          child: Text(l10n.backupSaveWithoutPassword),
        ),
        FilledButton(
          key: const ValueKey('backup-encrypt-button'),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(EncryptBackup(_passphrase.text));
            }
          },
          child: Text(l10n.backupEncryptAndSave),
        ),
      ],
    );
  }

  /// A plain export still gets the explicit "unencrypted" warning.
  Future<void> _confirmPlain() async {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.shield_outlined),
        title: Text(l10n.backupExportWarningTitle),
        content: Text(l10n.backupExportWarningBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const ValueKey('backup-export-continue'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonContinue),
          ),
        ],
      ),
    );
    if (proceed == true && mounted) {
      navigator.pop(const PlainBackup());
    }
  }
}

class _PassphrasePromptDialog extends StatefulWidget {
  const _PassphrasePromptDialog({required this.previousAttemptFailed});

  final bool previousAttemptFailed;

  @override
  State<_PassphrasePromptDialog> createState() =>
      _PassphrasePromptDialogState();
}

class _PassphrasePromptDialogState extends State<_PassphrasePromptDialog> {
  final _passphrase = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _passphrase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void submit() {
      if (_passphrase.text.isNotEmpty) {
        Navigator.of(context).pop(_passphrase.text);
      }
    }

    return AlertDialog(
      icon: const Icon(Icons.lock_outline),
      title: Text(l10n.backupEnterPassphraseTitle),
      content: _PassphraseField(
        fieldKey: const ValueKey('backup-restore-passphrase-field'),
        controller: _passphrase,
        label: l10n.backupPassphraseLabel,
        obscure: _obscure,
        autofocus: true,
        errorText: widget.previousAttemptFailed
            ? l10n.backupWrongPassphrase
            : null,
        onToggle: () => setState(() => _obscure = !_obscure),
        onSubmitted: (_) => submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const ValueKey('backup-restore-passphrase-button'),
          onPressed: submit,
          child: Text(l10n.backupRestoreAction),
        ),
      ],
    );
  }
}

class _PassphraseField extends StatelessWidget {
  const _PassphraseField({
    required this.fieldKey,
    required this.controller,
    required this.label,
    required this.obscure,
    required this.onToggle,
    this.validator,
    this.errorText,
    this.autofocus = false,
    this.onSubmitted,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final bool obscure;
  final VoidCallback onToggle;
  final FormFieldValidator<String>? validator;
  final String? errorText;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      key: fieldKey,
      controller: controller,
      obscureText: obscure,
      autofocus: autofocus,
      enableSuggestions: false,
      autocorrect: false,
      keyboardType: TextInputType.visiblePassword,
      textDirection: TextDirection.ltr,
      onFieldSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
        errorMaxLines: 2,
        suffixIcon: IconButton(
          tooltip: obscure
              ? l10n.backupShowPassphrase
              : l10n.backupHidePassphrase,
          onPressed: onToggle,
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
        ),
      ),
      validator: validator,
    );
  }
}
